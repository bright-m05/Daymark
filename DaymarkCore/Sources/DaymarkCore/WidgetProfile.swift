import Foundation

public struct WidgetProfile: Identifiable, Codable, Equatable, Sendable {
    public var id: UUID
    public var name: String
    public var dayID: UUID
    public var detailed: Bool
    public init(id: UUID = UUID(), name: String, dayID: UUID, detailed: Bool = true) {
        self.id = id; self.name = name; self.dayID = dayID; self.detailed = detailed
    }
    enum CodingKeys: String, CodingKey { case id, name, dayID, detailed }
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        name = try c.decode(String.self, forKey: .name)
        dayID = try c.decode(UUID.self, forKey: .dayID)
        detailed = try c.decodeIfPresent(Bool.self, forKey: .detailed) ?? true
    }
}
extension DaySnapshot {
    /// Resolve the widget's day and local display choice from the read-only snapshot.
    public func widgetDay(profileID: String?, dayID: String?, detailedOverride: Bool?, legacyDetailed: Bool) -> DayRecord? {
        let profile: WidgetProfile?
        let chosen: DayRecord?
        if let profileID {
            guard let saved = widgetProfiles.first(where: { $0.id.uuidString == profileID }) else { return nil }
            profile = saved
            chosen = events.first { $0.id == saved.dayID }
        } else {
            profile = nil
            if let dayID { chosen = events.first { $0.id.uuidString == dayID } }
            else { chosen = events.first { $0.id == defaultDayID } ?? events.first }
        }
        guard var chosen else { return nil }
        chosen.detailed = chosen.time != nil && (detailedOverride ?? profile?.detailed ?? legacyDetailed)
        return chosen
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
