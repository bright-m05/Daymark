import Foundation
import Testing
@testable import DaymarkCore

func calendar(_ zone: String = "Asia/Shanghai") -> Calendar {
    var value = Calendar(identifier: .gregorian)
    value.timeZone = TimeZone(identifier: zone)!
    return value
}
func date(_ text: String, _ zone: String = "Asia/Shanghai") -> Date {
    let format = DateFormatter()
    format.locale = Locale(identifier: "en_US_POSIX")
    format.timeZone = TimeZone(identifier: zone)
    format.dateFormat = "yyyy-MM-dd HH:mm"
    return format.date(from: text)!
}
func day(_ civil: CivilDate = CivilDate(year: 2026, month: 11, day: 30), kind: DayKind = .record, time: ClockTime? = nil, annual: Bool = false) -> DayRecord {
    DayRecord(name: "测试日子", kind: kind, date: civil, time: time, annual: annual)
}

@Test func recordChangesAtMidnight() throws {
    let e = day()
    #expect(try DayCounter.value(for: e, now: date("2026-11-30 23:59"), calendar: calendar()).days == "0")
    #expect(try DayCounter.value(for: e, now: date("2026-12-01 00:00"), calendar: calendar()).days == "1")
}
@Test func countdownHoldsTodayUntilMidnight() throws {
    let e = day(kind: .countdown, annual: true)
    #expect(try DayCounter.value(for: e, now: date("2026-11-30 23:59"), calendar: calendar()).state == .today)
    #expect(try DayCounter.value(for: e, now: date("2026-12-01 00:00"), calendar: calendar()).days == "364")
}
@Test func preciseUsesElapsedTimeAndSuppressesZeroDecimal() throws {
    let e = day(time: ClockTime(hour: 12, minute: 0))
    #expect(try DayCounter.value(for: e, now: date("2026-12-01 12:00"), calendar: calendar()).days == "1")
    let value = try DayCounter.value(for: e, now: date("2026-12-02 00:30"), calendar: calendar())
    #expect(value.days == "1.5")
    #expect(value.totalMinutes == 2190)
}
@Test func pastCountdownIsPastAndFutureRecordStartsAtZero() throws {
    #expect(try DayCounter.value(for: day(kind: .countdown), now: date("2026-12-01 00:00"), calendar: calendar()).state == .past)
    #expect(try DayCounter.value(for: day(), now: date("2026-11-29 00:00"), calendar: calendar()).days == "0")
}
@Test func civilDaysIgnoreDSTAndLeapYearClamps() throws {
    let e = day(CivilDate(year: 2026, month: 3, day: 8))
    #expect(try DayCounter.value(for: e, now: date("2026-03-09 00:00", "America/New_York"), calendar: calendar("America/New_York")).days == "1")
    let leap = day(CivilDate(year: 2024, month: 2, day: 29), kind: .countdown, annual: true)
    #expect(try DayCounter.value(for: leap, now: date("2026-02-28 12:00"), calendar: calendar()).state == .today)
    #expect(try DayCounter.value(for: leap, now: date("2028-02-28 12:00"), calendar: calendar()).days == "1")
}

@Test func preciseMinuteBoundariesDoNotLoseAMinute() throws {
    let e = day(time: ClockTime(hour: 12, minute: 0))
    #expect(try DayCounter.value(for: e, now: date("2026-11-30 12:13"), calendar: calendar()).totalMinutes == 13)
    #expect(try DayCounter.value(for: e, now: date("2026-11-30 11:47"), calendar: calendar()).totalMinutes == 0)
    let countdown = day(kind: .countdown, time: ClockTime(hour: 12, minute: 0))
    #expect(try DayCounter.value(for: countdown, now: date("2026-11-30 11:47"), calendar: calendar()).totalMinutes == 13)
}
