import Foundation
public struct DaySnapshot: Codable, Equatable, Sendable {
    public var schemaVersion: Int = 2
    public var revision: UUID = UUID()
    public var savedAt: Date = Date()
    public var preferences = DayPreferences()
    public var widgetProfiles: [WidgetProfile] = []
    public var events: [DayRecord]
    public var defaultDayID: UUID?
    public init(events: [DayRecord] = [], defaultDayID: UUID? = nil) { self.events = events; self.defaultDayID = defaultDayID }
    public func validated() throws -> DaySnapshot {
        guard schemaVersion == 2 else { throw DaymarkError.unsupportedSchema }
        guard Set(events.map(\.id)).count == events.count,
              defaultDayID == nil || events.contains(where: { $0.id == defaultDayID }) else { throw DaymarkError.invalidSnapshot }
        guard Set(widgetProfiles.map(\.id)).count == widgetProfiles.count else { throw DaymarkError.invalidSnapshot }
        for profile in widgetProfiles {
            guard !profile.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, profile.name.count <= 60,
                  events.contains(where: { $0.id == profile.dayID }) else { throw DaymarkError.invalidSnapshot }
        }
        for event in events {
            guard !event.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, event.name.count <= 60 else { throw DaymarkError.invalidName }
            _ = try event.date.resolved(in: Calendar(identifier: .gregorian), time: event.time)
            guard event.kind != .record || !event.annual else { throw DaymarkError.invalidSnapshot }
            guard event.note.count <= 4000, Set(event.chapters.map(\.id)).count == event.chapters.count,
                  Self.safeAsset(event.appearance.photo), Self.hex(event.appearance.background), Self.hex(event.appearance.foreground),
                  event.appearance.foregroundOverride.map(Self.hex) ?? true else { throw DaymarkError.invalidSnapshot }
            for chapter in event.chapters {
                guard !chapter.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, chapter.name.count <= 60,
                      chapter.end >= chapter.start, chapter.value.totalMinutes >= 0, (chapter.legacyNote?.count ?? 0) <= 4000,
                      Double(chapter.value.days).map({ $0.isFinite && $0 >= 0 }) == true else { throw DaymarkError.invalidSnapshot }
            }
        }
        guard !preferences.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              preferences.name.count <= 60, Self.safeAsset(preferences.avatar) else { throw DaymarkError.invalidSnapshot }
        return self
    }
}
extension DaySnapshot {
    enum CodingKeys: String, CodingKey { case schemaVersion, revision, savedAt, events, defaultDayID, preferences, widgetProfiles }
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let version = try c.decode(Int.self, forKey: .schemaVersion)
        guard (1...2).contains(version) else { throw DaymarkError.unsupportedSchema }
        schemaVersion = 2
        revision = try c.decode(UUID.self, forKey: .revision); savedAt = try c.decode(Date.self, forKey: .savedAt)
        events = try c.decode([DayRecord].self, forKey: .events)
        defaultDayID = try c.decodeIfPresent(UUID.self, forKey: .defaultDayID)
        widgetProfiles = try c.decodeIfPresent([WidgetProfile].self, forKey: .widgetProfiles) ?? []
        preferences = try c.decodeIfPresent(DayPreferences.self, forKey: .preferences) ?? DayPreferences()
    }
    public var orderedEvents: [DayRecord] { events.filter(\.pinned) + events.filter { !$0.pinned } }
    public static func safeAsset(_ name: String?) -> Bool {
        guard let name else { return true }
        return !name.isEmpty && name.count <= 100 && !name.contains("..") && name.allSatisfy { $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "." || $0 == "-" || $0 == "_") }
    }
    static func hex(_ value: String) -> Bool { value.count == 6 && value.allSatisfy(\.isHexDigit) }
    public func merging(_ incoming: DaySnapshot) throws -> DaySnapshot {
        _ = try incoming.validated()
        var result = self
        var remapped: [UUID: UUID] = [:]
        for event in incoming.events {
            if result.events.contains(event) { remapped[event.id] = event.id; continue }
            var copy = event
            if result.events.contains(where: { $0.id == copy.id }) { copy.id = UUID() }
            remapped[event.id] = copy.id; result.events.append(copy)
        }
        for profile in incoming.widgetProfiles {
            var copy = profile; copy.dayID = remapped[profile.dayID] ?? profile.dayID
            if result.widgetProfiles.contains(copy) { continue }
            if result.widgetProfiles.contains(where: { $0.id == copy.id }) { copy.id = UUID() }
            result.widgetProfiles.append(copy)
        }
        return try result.validated()
    }
}
public struct WidgetReceipt: Codable, Equatable, Sendable {
    public var revision: UUID
    public var dayID: UUID?
    public var readAt: Date
    public init(revision: UUID, dayID: UUID?, readAt: Date) { self.revision = revision; self.dayID = dayID; self.readAt = readAt }
}
