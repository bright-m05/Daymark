import Foundation

public struct StorageLink: Codable, Sendable {
    public var sharedPath: String
    public var localRevision: UUID?
    public init(sharedPath: String, localRevision: UUID?) { self.sharedPath = sharedPath; self.localRevision = localRevision }
    public func prefersShared(path: String, local: DaySnapshot?, shared: DaySnapshot?) -> Bool {
        shared != nil && path == sharedPath && local?.revision == localRevision
    }
    public static func load(from localDirectory: URL) -> StorageLink? {
        guard let data = try? Data(contentsOf: localDirectory.appendingPathComponent("storage-link.json")) else { return nil }
        return try? JSONDecoder().decode(Self.self, from: data)
    }
    public func save(to localDirectory: URL) throws {
        try FileManager.default.createDirectory(at: localDirectory, withIntermediateDirectories: true)
        try JSONEncoder().encode(self).write(to: localDirectory.appendingPathComponent("storage-link.json"), options: .atomic)
    }
}
