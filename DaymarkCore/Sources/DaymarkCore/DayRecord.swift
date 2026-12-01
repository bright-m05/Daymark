import Foundation

public enum DayKind: String, Codable, CaseIterable, Sendable { case countdown, record }
public struct CivilDate: Codable, Equatable, Sendable {
    public var year: Int
    public var month: Int
    public var day: Int
    public init(year: Int, month: Int, day: Int) { self.year = year; self.month = month; self.day = day }
}
public struct ClockTime: Codable, Equatable, Sendable {
    public var hour: Int
    public var minute: Int
    public init(hour: Int, minute: Int) { self.hour = hour; self.minute = minute }
}
public struct DayRecord: Identifiable, Codable, Equatable, Sendable {
    public var id: UUID
    public var name: String
    public var kind: DayKind
    public var date: CivilDate
    public var time: ClockTime?
    public var annual: Bool
    public var calendarStyle: CalendarStyle = .solar
    public var appearance = DayAppearance()
    public var note = ""
    public var pinned = false
    public var chapters: [DayChapter] = []
    public var detailed: Bool
    public init(id: UUID = UUID(), name: String, kind: DayKind, date: CivilDate, time: ClockTime? = nil, annual: Bool = false, detailed: Bool = false) {
        self.id = id; self.name = name; self.kind = kind; self.date = date
        self.time = time; self.annual = annual; self.detailed = detailed
    }
}
extension DayRecord {
    enum CodingKeys: String, CodingKey { case id, name, kind, date, time, annual, detailed, calendarStyle, appearance, note, pinned, chapters }
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id); name = try c.decode(String.self, forKey: .name)
        kind = try c.decode(DayKind.self, forKey: .kind); date = try c.decode(CivilDate.self, forKey: .date)
        time = try c.decodeIfPresent(ClockTime.self, forKey: .time)
        annual = try c.decodeIfPresent(Bool.self, forKey: .annual) ?? false
        detailed = try c.decodeIfPresent(Bool.self, forKey: .detailed) ?? false
        calendarStyle = try c.decodeIfPresent(CalendarStyle.self, forKey: .calendarStyle) ?? .solar
        appearance = try c.decodeIfPresent(DayAppearance.self, forKey: .appearance) ?? DayAppearance()
        note = try c.decodeIfPresent(String.self, forKey: .note) ?? ""
        pinned = try c.decodeIfPresent(Bool.self, forKey: .pinned) ?? false
        chapters = try c.decodeIfPresent([DayChapter].self, forKey: .chapters) ?? []
    }
}
public enum DayState: String, Codable, Sendable { case countdown, record, today, past }
public struct DayValue: Codable, Equatable, Sendable {
    public let state: DayState
    public let days: String
    public let totalMinutes: Int
    public init(state: DayState, days: String, totalMinutes: Int) { self.state = state; self.days = days; self.totalMinutes = totalMinutes }
}
