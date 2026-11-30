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
    public var detailed: Bool
    public init(id: UUID = UUID(), name: String, kind: DayKind, date: CivilDate, time: ClockTime? = nil, annual: Bool = false, detailed: Bool = false) {
        self.id = id; self.name = name; self.kind = kind; self.date = date
        self.time = time; self.annual = annual; self.detailed = detailed
    }
}
public enum DayState: String, Sendable { case countdown, record, today, past }
public struct DayValue: Equatable, Sendable {
    public let state: DayState
    public let days: String
    public let totalMinutes: Int
    public init(state: DayState, days: String, totalMinutes: Int) { self.state = state; self.days = days; self.totalMinutes = totalMinutes }
}
