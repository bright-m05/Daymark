import Foundation
public struct DaySnapshot: Codable, Equatable, Sendable {
    public var schemaVersion: Int = 1
    public var revision: UUID = UUID()
    public var savedAt: Date = Date()
    public var events: [DayRecord]
    public var defaultDayID: UUID?
    public init(events: [DayRecord] = [], defaultDayID: UUID? = nil) { self.events = events; self.defaultDayID = defaultDayID }
    public func validated() throws -> DaySnapshot {
        guard schemaVersion == 1 else { throw DaymarkError.unsupportedSchema }
        guard Set(events.map(\.id)).count == events.count,
              defaultDayID == nil || events.contains(where: { $0.id == defaultDayID }) else { throw DaymarkError.invalidSnapshot }
        for event in events {
            guard !event.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, event.name.count <= 60 else { throw DaymarkError.invalidName }
            _ = try event.date.resolved(in: Calendar(identifier: .gregorian), time: event.time)
            guard event.kind != .record || !event.annual else { throw DaymarkError.invalidSnapshot }
        }
        return self
    }
}
public struct WidgetReceipt: Codable, Equatable, Sendable {
    public var revision: UUID
    public var dayID: UUID?
    public var readAt: Date
    public init(revision: UUID, dayID: UUID?, readAt: Date) { self.revision = revision; self.dayID = dayID; self.readAt = readAt }
}
