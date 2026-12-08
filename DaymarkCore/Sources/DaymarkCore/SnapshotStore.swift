import Foundation

/// Only the containing app writes days.json. Widget processes only read it and
/// write a separate receipt; atomic replacement prevents partial JSON reads.
public struct SnapshotStore: Sendable {
    public let directory: URL
    public init(directory: URL) { self.directory = directory }
    public var fileURL: URL { directory.appendingPathComponent("days.json") }
    public var recoveryURL: URL { directory.appendingPathComponent("days.recovery.json") }
    public var previousURL: URL { directory.appendingPathComponent("days.previous.json") }
    private var receiptURL: URL { directory.appendingPathComponent("widget-receipt.json") }
    public func load() throws -> DaySnapshot? {
        guard FileManager.default.fileExists(atPath: fileURL.path) else { return nil }
        let data = try Data(contentsOf: fileURL)
        do { return try JSONDecoder().decode(DaySnapshot.self, from: data).validated() }
        catch {
            if !FileManager.default.fileExists(atPath: recoveryURL.path) { try? data.write(to: recoveryURL, options: .atomic) }
            throw error
        }
    }
    public func loadPrevious() throws -> DaySnapshot? {
        guard FileManager.default.fileExists(atPath: previousURL.path) else { return nil }
        return try JSONDecoder().decode(DaySnapshot.self, from: Data(contentsOf: previousURL)).validated()
    }
    public func save(_ snapshot: DaySnapshot) throws {
        _ = try snapshot.validated()
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        if try load() != nil { try Data(contentsOf: fileURL).write(to: previousURL, options: .atomic) }
        try JSONEncoder().encode(snapshot).write(to: fileURL, options: .atomic)
        #if os(iOS)
        try FileManager.default.setAttributes([.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication], ofItemAtPath: fileURL.path)
        #endif
    }
    public func saveReceipt(_ receipt: WidgetReceipt) throws {
        try JSONEncoder().encode(receipt).write(to: receiptURL, options: .atomic)
    }
    public func receipt() throws -> WidgetReceipt? {
        guard FileManager.default.fileExists(atPath: receiptURL.path) else { return nil }
        return try JSONDecoder().decode(WidgetReceipt.self, from: Data(contentsOf: receiptURL))
    }
}

extension SnapshotStore {
    /// Explicit user-approved replacement can recover a corrupt library, preserving the old bytes.
    public func replaceWithBackup(_ snapshot: DaySnapshot) throws {
        _ = try snapshot.validated()
        let data = try JSONEncoder().encode(snapshot)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        if FileManager.default.fileExists(atPath: fileURL.path) {
            let retained = directory.appendingPathComponent("before-restore-" + UUID().uuidString + ".json")
            try Data(contentsOf: fileURL).write(to: retained, options: .atomic)
        }
        try data.write(to: fileURL, options: .atomic)
        #if os(iOS)
        try FileManager.default.setAttributes([.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication], ofItemAtPath: fileURL.path)
        #endif
    }
}
