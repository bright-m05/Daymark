import Foundation

public enum CalendarStyle: String, Codable, CaseIterable, Sendable { case solar, lunar }
public enum CalendarTheme: String, Codable, CaseIterable, Sendable { case classic, retro, minimal, solid, custom }
public enum AppLanguage: String, Codable, CaseIterable, Sendable { case system, zh, en }
public struct DayAppearance: Codable, Equatable, Sendable {
    public var theme: CalendarTheme = .minimal
    public var background = "F7FAFF"
    public var foreground = "365E99"
    /// Absent in old backups: preset themes retain their original ink.
    public var foregroundOverride: String?
    public var resolvedForeground: String {
        if let foregroundOverride { return foregroundOverride }
        switch theme {
        case .classic: return "191919"
        case .retro: return "FFF1DF"
        case .minimal: return "45667B"
        case .solid, .custom: return foreground
        }
    }
    public var photo: String?
    public init() {}
}
public struct DayPreferences: Codable, Equatable, Sendable {
    public var name = "Daymark"
    public var avatar: String?
    public var language: AppLanguage = .system
    public var accountID = UUID()
    public init() {}
}
public struct DayChapter: Identifiable, Codable, Equatable, Sendable {
    public var id = UUID()
    public var name: String
    public var start: Date
    public var end: Date
    public var precise: Bool
    public var timeZoneID: String?
    public var legacyNote: String?
    public var value: DayValue
    public init(name: String, start: Date, end: Date, precise: Bool, calendar: Calendar = .current) throws {
        guard end >= start else { throw DaymarkError.invalidDate }
        self.name = name; self.start = start; self.end = end; self.precise = precise; self.timeZoneID = calendar.timeZone.identifier
        var civil = Calendar(identifier: .gregorian); civil.timeZone = calendar.timeZone
        let clock = precise ? ClockTime(hour: civil.component(.hour, from: start), minute: civil.component(.minute, from: start)) : nil
        value = try DayCounter.value(for: DayRecord(name: name, kind: .record, date: CivilDate(start, calendar: civil), time: clock), now: end, calendar: civil)
    }
}
extension DayChapter {
    public func edited(name: String, start: Date, end: Date) throws -> DayChapter {
        guard !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, name.count <= 60, end >= start else { throw DaymarkError.invalidSnapshot }
        var result = self; result.name = name
        if start != self.start || end != self.end {
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = timeZoneID.flatMap(TimeZone.init(identifier:)) ?? .current
            result = try DayChapter(name: name, start: start, end: end, precise: precise, calendar: calendar)
            result.id = id; result.legacyNote = legacyNote
        }
        return result
    }
}
extension DayRecord {
    public func archiving(at end: Date = Date(), calendar: Calendar = .current) throws -> DayRecord {
        var civil = Calendar(identifier: .gregorian); civil.timeZone = calendar.timeZone
        let start = try date.resolved(in: civil, time: time)
        guard kind == .record else { throw DaymarkError.invalidSnapshot }
        var copy = self
        let prefix = "子日历_"
        let numbers = Set(chapters.compactMap { chapter -> Int? in
            guard chapter.name.hasPrefix(prefix) else { return nil }
            let suffix = chapter.name.dropFirst(prefix.count)
            guard !suffix.isEmpty, suffix.allSatisfy({ $0.isASCII && $0.isNumber }),
                  let number = Int(suffix), number > 0 else { return nil }
            return number
        })
        var number = chapters.count + 1
        if let highest = numbers.max(), highest < Int.max {
            number = max(number, highest + 1)
        } else if numbers.contains(Int.max) {
            // At most chapters.count numbers are occupied, so a free positive
            // number always exists at or below chapters.count + 1.
            while numbers.contains(number) { number -= 1 }
        }
        copy.chapters.append(try DayChapter(name: "子日历_\(number)", start: start, end: end, precise: time != nil, calendar: civil))
        copy.date = CivilDate(end, calendar: civil)
        if time != nil { copy.time = ClockTime(hour: civil.component(.hour, from: end), minute: civil.component(.minute, from: end)) }
        return copy
    }
}
public enum LunarCalendar {
    /// The stored civil date always identifies an actual Gregorian day.
    public static func occurrence(of original: Date, near now: Date, time: ClockTime?, zone: TimeZone) throws -> Date {
        var lunar = Calendar(identifier: .chinese); lunar.timeZone = zone
        var solar = Calendar(identifier: .gregorian); solar.timeZone = zone
        let wanted = lunar.dateComponents([.month, .day, .isLeapMonth], from: original)
        guard let year = lunar.dateInterval(of: .year, for: now) else { throw DaymarkError.invalidDate }
        func candidate(_ yearStart: Date) throws -> Date {
            var cursor = yearStart
            var regular: Date?
            var leap: Date?
            for _ in 0..<14 {
                let parts = lunar.dateComponents([.month, .isLeapMonth], from: cursor)
                if parts.month == wanted.month {
                    let length = lunar.range(of: .day, in: .month, for: cursor)?.count ?? 29
                    let chosen = lunar.date(byAdding: .day, value: min(wanted.day ?? 1, length) - 1, to: cursor)!
                    if parts.isLeapMonth == true { leap = chosen } else { regular = chosen }
                }
                guard let next = lunar.date(byAdding: .month, value: 1, to: cursor) else { break }
                if next >= (lunar.dateInterval(of: .year, for: yearStart)?.end ?? .distantFuture) { break }
                cursor = next
            }
            guard let chosen = wanted.isLeapMonth == true ? (leap ?? regular) : regular else { throw DaymarkError.invalidDate }
            return try CivilDate(chosen, calendar: solar).resolved(in: solar, time: time)
        }
        let current = try candidate(year.start)
        if solar.startOfDay(for: current) >= solar.startOfDay(for: now) { return current }
        return try candidate(year.end)
    }
    public static func label(for date: Date, locale: Locale = Locale(identifier: "zh_CN")) -> String {
        let formatter = DateFormatter(); formatter.calendar = Calendar(identifier: .chinese)
        formatter.locale = locale; formatter.dateFormat = "U年MMMdd"
        return formatter.string(from: date)
    }
}
