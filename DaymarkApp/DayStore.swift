import Foundation
import Observation
import WidgetKit
import UIKit
import ImageIO
import DaymarkCore

@MainActor @Observable
final class DayStore {
    private(set) var snapshot = DaySnapshot()
    private(set) var access = SharedAccess.resolve()
    private(set) var receipt: WidgetReceipt?
    private(set) var storageIssue: String?
    var message: String?
    var unsavedEditors: Set<UUID> = []
    var openEditors: Set<UUID> = []
    private(set) var unresolvedStorageConflict = false
    var pendingWidgetURL: URL?
    var approvedWidgetURL: URL?
    let cloud: CloudSync
    private var disk: SnapshotStore
    private let localDisk: SnapshotStore
    var directory: URL { disk.directory }
    var assets: URL { directory.appendingPathComponent("assets", isDirectory: true) }
    var canSave: Bool { storageIssue == nil }
    var canSync: Bool { canSave && !unresolvedStorageConflict }
    var canRestorePrevious: Bool { storageIssue != nil && FileManager.default.fileExists(atPath: disk.previousURL.path) }
    var language: AppLanguage { snapshot.preferences.language }
    init() {
        let local = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("Daymark")
        localDisk = SnapshotStore(directory: local)
        disk = SnapshotStore(directory: local)
        cloud = CloudSync(folder: local)
        reload()
        cloud.start(store: self)
    }
    func reload() {
        unresolvedStorageConflict = false
        access = SharedAccess.resolve()
        if let shared = access.store, shared.directory != disk.directory {
            do {
                let local = try disk.load()
                if let local { snapshot = local }
                let remote = try shared.load()
                let keepLocalForRecovery = local == nil && remote == nil && (try? disk.loadPrevious()) != nil
                if StorageLink.load(from: localDisk.directory)?.prefersShared(path: shared.directory.path, local: local, shared: remote) == true {
                    disk = shared
                } else if remote == nil && !keepLocalForRecovery {
                    if let local {
                        try copyAssets(snapshot: local, from: disk.directory, to: shared.directory)
                        try shared.save(local)
                    }
                    try StorageLink(sharedPath: shared.directory.path, localRevision: local?.revision).save(to: localDisk.directory)
                    disk = shared
                } else if keepLocalForRecovery {
                    // Leave the previous file accessible until the user chooses to restore it.
                } else if local == nil || (local?.events == remote?.events && local?.preferences == remote?.preferences && local?.defaultDayID == remote?.defaultDayID && local?.widgetProfiles == remote?.widgetProfiles) {
                    try StorageLink(sharedPath: shared.directory.path, localRevision: local?.revision).save(to: localDisk.directory)
                    disk = shared
                } else {
                    unresolvedStorageConflict = true
                    message = l("发现两份数据，已保留本机数据。请在小组件连接页选择使用哪份。", "Two libraries found. Choose one in widget connection settings.")
                }
            } catch { storageIssue = error.localizedDescription; return }
        }
        do {
            let stored = try disk.load()
            if stored == nil {
                if (try? disk.loadPrevious()) != nil {
                    storageIssue = l("本机资料文件缺失。可在数据同步页恢复上一份本机资料。", "The local library file is missing. Restore the previous copy in Data Sync.")
                    return
                }
                try cloud.resetBaselineForRecovery()
            }
            snapshot = stored ?? DaySnapshot()
            receipt = try? access.store?.receipt()
            storageIssue = nil
            UserDefaults.standard.set(language.rawValue, forKey: "daymark.language")
            if stored != nil { mirrorSharedLibrary() }
        } catch { storageIssue = error.localizedDescription }
    }
    func save(_ event: DayRecord) throws {
        var next = snapshot
        if let i = next.events.firstIndex(where: { $0.id == event.id }) { next.events[i] = event } else { next.events.append(event) }
        if next.defaultDayID == nil { next.defaultDayID = event.id }
        try commit(next)
    }
    func delete(_ id: UUID) throws {
        var next = snapshot; next.events.removeAll { $0.id == id }; next.widgetProfiles.removeAll { $0.dayID == id }
        if next.defaultDayID == id { next.defaultDayID = next.events.first?.id }
        try commit(next)
    }
    func togglePin(_ event: DayRecord) throws { var copy = event; copy.pinned.toggle(); try save(copy) }
    func reorder(_ ids: [UUID], pinned: Bool) throws {
        var next = snapshot
        let selected = next.events.filter { $0.pinned == pinned }
        guard Set(ids) == Set(selected.map(\.id)), ids.count == selected.count else { throw DaymarkError.invalidSnapshot }
        let mapped = ids.compactMap { id in selected.first { $0.id == id } }
        next.events = pinned ? mapped + next.events.filter { !$0.pinned } : next.events.filter(\.pinned) + mapped
        try commit(next)
    }
    func saveWidget(_ profile: WidgetProfile) throws {
        var next = snapshot
        if let i = next.widgetProfiles.firstIndex(where: { $0.id == profile.id }) { next.widgetProfiles[i] = profile }
        else { next.widgetProfiles.append(profile) }
        try commit(next)
    }
    func deleteWidget(_ id: UUID) throws { var next = snapshot; next.widgetProfiles.removeAll { $0.id == id }; try commit(next) }
    func setDefault(_ id: UUID) throws { var next = snapshot; next.defaultDayID = id; try commit(next) }
    func preferences(_ value: DayPreferences) throws { var next = snapshot; next.preferences = value; try commit(next) }
    func applyCloudChanges(_ changes: [CloudChange]) throws {
        var updated = snapshot
        try updated.applyCloud(changes)
        if updated != snapshot { try commit(updated, queueSync: false) }
    }
    private func commit(_ updated: DaySnapshot, queueSync: Bool = true) throws {
        guard canSave else { throw DaymarkError.invalidSnapshot }
        var next = updated; next.revision = UUID(); next.savedAt = Date()
        try disk.save(next); snapshot = next
        mirrorSharedLibrary()
        UserDefaults.standard.set(language.rawValue, forKey: "daymark.language")
        WidgetCenter.shared.reloadTimelines(ofKind: "DaymarkDay")
        if queueSync { cloud.localEdit(self) }
    }
    private func copyAssets(snapshot: DaySnapshot, from source: URL, to destination: URL) throws {
        let names = Set(snapshot.events.compactMap(\.appearance.photo) + [snapshot.preferences.avatar].compactMap { $0 })
        let folder = destination.appendingPathComponent("assets")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        for name in names {
            let bytes = try Data(contentsOf: source.appendingPathComponent("assets").appendingPathComponent(name))
            let target = folder.appendingPathComponent(name)
            if let existing = try? Data(contentsOf: target) {
                guard existing == bytes else { throw DaymarkError.invalidSnapshot }
            } else { try bytes.write(to: target, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication]) }
        }
    }
    private func mirrorSharedLibrary() {
        guard disk.directory != localDisk.directory else { return }
        do {
            if try localDisk.load()?.revision != snapshot.revision {
                try copyAssets(snapshot: snapshot, from: directory, to: localDisk.directory)
                try localDisk.save(snapshot)
            }
            try StorageLink(sharedPath: directory.path, localRevision: snapshot.revision).save(to: localDisk.directory)
        } catch { message = l("数据已保存，但本机安全副本未更新，请导出备份。", "Saved, but the local safety copy could not update. Please export a backup.") }
    }
    func resolveStorageConflict(useLocal: Bool) throws {
        guard let shared = access.store else { throw DaymarkError.unavailableGroup }
        try cloud.resetBaselineForRecovery()
        if useLocal {
            guard let local = try localDisk.load() else { throw DaymarkError.invalidSnapshot }
            try copyAssets(snapshot: local, from: localDisk.directory, to: shared.directory)
            try shared.replaceWithBackup(local)
            snapshot = local
        } else {
            guard let remote = try shared.load() else { throw DaymarkError.invalidSnapshot }
            try copyAssets(snapshot: remote, from: shared.directory, to: localDisk.directory)
            try localDisk.replaceWithBackup(remote)
            snapshot = remote
        }
        disk = shared; storageIssue = nil; mirrorSharedLibrary(); reload()
        WidgetCenter.shared.reloadTimelines(ofKind: "DaymarkDay")
        cloud.localEdit(self)
    }

    func restorePreviousLibrary() throws {
        guard storageIssue != nil, let previous = try disk.loadPrevious() else { throw DaymarkError.invalidSnapshot }
        try cloud.resetBaselineForRecovery()
        try disk.replaceWithBackup(previous)
        reload()
        WidgetCenter.shared.reloadTimelines(ofKind: "DaymarkDay")
        cloud.localEdit(self)
    }
    func perform(feedback: DayHaptics.Event? = nil, _ action: () throws -> Void) {
        do { try action(); if let feedback { DayHaptics.play(feedback) } }
        catch { message = error.localizedDescription; DayHaptics.play(.error) }
    }
    func refreshWidgets() { WidgetCenter.shared.reloadTimelines(ofKind: "DaymarkDay"); reload() }
    func imageURL(_ name: String?) -> URL? {
        guard let name, DaySnapshot.safeAsset(name) else { return nil }
        return assets.appendingPathComponent(name)
    }
    func storePhoto(_ data: Data) throws -> String {
        guard data.count <= 25 * 1024 * 1024,
              let source = CGImageSourceCreateWithData(data as CFData, [kCGImageSourceShouldCache: false] as CFDictionary),
              let thumbnail = CGImageSourceCreateThumbnailAtIndex(source, 0, [kCGImageSourceCreateThumbnailFromImageAlways: true,
                  kCGImageSourceCreateThumbnailWithTransform: true, kCGImageSourceThumbnailMaxPixelSize: 1600] as CFDictionary),
              let jpeg = UIImage(cgImage: thumbnail).jpegData(compressionQuality: 0.85) else { throw DaymarkError.invalidSnapshot }
        try FileManager.default.createDirectory(at: assets, withIntermediateDirectories: true)
        let name = UUID().uuidString + ".jpg"
        try jpeg.write(to: assets.appendingPathComponent(name), options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        return name
    }
    func backup() throws -> Data {
        let names = Set(snapshot.events.compactMap(\.appearance.photo) + [snapshot.preferences.avatar].compactMap { $0 })
        var images: [String: Data] = [:]
        for name in names { images[name] = try Data(contentsOf: assets.appendingPathComponent(name)) }
        return try DayBackup(snapshot: snapshot, assets: images).encoded()
    }
    func restore(_ backup: DayBackup, merge: Bool) throws {
        _ = try backup.validated()
        var incoming = backup.snapshot
        var names: [String: String] = [:]
        try FileManager.default.createDirectory(at: assets, withIntermediateDirectories: true)
        for (name, data) in backup.assets {
            guard UIImage(data: data) != nil else { throw DaymarkError.invalidSnapshot }
            if let current = try? Data(contentsOf: assets.appendingPathComponent(name)), current == data {
                names[name] = name; continue
            }
            let newName = UUID().uuidString + ".jpg"
            try data.write(to: assets.appendingPathComponent(newName), options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication]); names[name] = newName
        }
        for i in incoming.events.indices { if let name = incoming.events[i].appearance.photo { incoming.events[i].appearance.photo = names[name] } }
        if let name = incoming.preferences.avatar { incoming.preferences.avatar = names[name] }
        let next = try merge ? snapshot.merging(incoming) : incoming
        if !canSave && !merge {
            try cloud.resetBaselineForRecovery()
            var replacement = next; replacement.revision = UUID(); replacement.savedAt = Date()
            try disk.replaceWithBackup(replacement); storageIssue = nil
            reload()
            cloud.localEdit(self)
        } else { try commit(next) }
        WidgetCenter.shared.reloadTimelines(ofKind: "DaymarkDay")
    }
}
