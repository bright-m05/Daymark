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
    private var disk: SnapshotStore
    var directory: URL { disk.directory }
    var assets: URL { directory.appendingPathComponent("assets", isDirectory: true) }
    var canSave: Bool { storageIssue == nil }
    var language: AppLanguage { snapshot.preferences.language }
    init() {
        let local = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("Daymark")
        disk = SnapshotStore(directory: local)
        reload()
    }
    func reload() {
        access = SharedAccess.resolve()
        // Use a previously working local store until its data has been copied successfully.
        if let shared = access.store, shared.directory != disk.directory {
            do {
                if try shared.load() == nil, let local = try disk.load() {
                    let destination = shared.directory.appendingPathComponent("assets")
                    try FileManager.default.createDirectory(at: destination, withIntermediateDirectories: true)
                    if FileManager.default.fileExists(atPath: assets.path) {
                        for source in try FileManager.default.contentsOfDirectory(at: assets, includingPropertiesForKeys: nil) {
                            let target = destination.appendingPathComponent(source.lastPathComponent)
                            if !FileManager.default.fileExists(atPath: target.path) { try FileManager.default.copyItem(at: source, to: target) }
                        }
                    }
                    try shared.save(local)
                }
                // Two existing stores require explicit import; never silently discard local records.
                if let local = try disk.load(), let remote = try shared.load(), (local.events != remote.events || local.preferences != remote.preferences || local.defaultDayID != remote.defaultDayID || local.widgetProfiles != remote.widgetProfiles) {
                    message = l("发现两份数据，继续使用本机数据；请通过备份导出后合并。", "Two libraries found. Export a backup before merging.")
                } else { disk = shared }
            } catch { storageIssue = error.localizedDescription; return }
        }
        do {
            snapshot = try disk.load() ?? DaySnapshot()
            receipt = try? access.store?.receipt()
            storageIssue = nil
            UserDefaults.standard.set(language.rawValue, forKey: "daymark.language")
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
        try WidgetDisplayStore(directory: directory).setDetailed(profile.detailed, for: profile.id)
        try commit(next)
    }
    func deleteWidget(_ id: UUID) throws { var next = snapshot; next.widgetProfiles.removeAll { $0.id == id }; try commit(next) }
    func setDefault(_ id: UUID) throws { var next = snapshot; next.defaultDayID = id; try commit(next) }
    func preferences(_ value: DayPreferences) throws { var next = snapshot; next.preferences = value; try commit(next) }
    private func commit(_ updated: DaySnapshot) throws {
        guard canSave else { throw DaymarkError.invalidSnapshot }
        var next = updated; next.revision = UUID(); next.savedAt = Date()
        try disk.save(next); snapshot = next
        UserDefaults.standard.set(language.rawValue, forKey: "daymark.language")
        WidgetCenter.shared.reloadTimelines(ofKind: "DaymarkDay")
    }
    func perform(_ action: () throws -> Void) { do { try action() } catch { message = error.localizedDescription } }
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
        var exported = snapshot
        for i in exported.widgetProfiles.indices {
            exported.widgetProfiles[i].detailed = WidgetDisplayStore(directory: directory).detailed(for: exported.widgetProfiles[i].id, fallback: exported.widgetProfiles[i].detailed)
        }
        return try DayBackup(snapshot: exported, assets: images).encoded()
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
        let previousIDs = Set(snapshot.widgetProfiles.map(\.id))
        let next = try merge ? snapshot.merging(incoming) : incoming
        if !canSave && !merge {
            var replacement = next; replacement.revision = UUID(); replacement.savedAt = Date()
            try disk.replaceWithBackup(replacement); storageIssue = nil
            snapshot = replacement; UserDefaults.standard.set(language.rawValue, forKey: "daymark.language")
            WidgetCenter.shared.reloadTimelines(ofKind: "DaymarkDay")
        } else { try commit(next) }
        for profile in next.widgetProfiles where !merge || !previousIDs.contains(profile.id) {
            try WidgetDisplayStore(directory: directory).setDetailed(profile.detailed, for: profile.id)
        }
        WidgetCenter.shared.reloadTimelines(ofKind: "DaymarkDay")
    }
}
