import Foundation

public struct WidgetProfile: Identifiable, Codable, Equatable, Sendable {
    public var id: UUID
    public var name: String
    public var dayID: UUID
    public var detailed: Bool
    public init(id: UUID = UUID(), name: String, dayID: UUID, detailed: Bool = false) {
        self.id = id; self.name = name; self.dayID = dayID; self.detailed = detailed
    }
}
/// Interactive widgets change only their own display file, never the app's library.
public struct WidgetDisplayStore: Sendable {
    public let directory: URL
    public init(directory: URL) { self.directory = directory.appendingPathComponent("widget-display", isDirectory: true) }
    private func url(_ id: UUID) -> URL { directory.appendingPathComponent(id.uuidString + ".json") }
    public func detailed(for id: UUID, fallback: Bool) -> Bool {
        guard let data = try? Data(contentsOf: url(id)), let result = try? JSONDecoder().decode(Bool.self, from: data) else { return fallback }
        return result
    }
    public func setDetailed(_ value: Bool, for id: UUID) throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try JSONEncoder().encode(value).write(to: url(id), options: .atomic)
    }
}
