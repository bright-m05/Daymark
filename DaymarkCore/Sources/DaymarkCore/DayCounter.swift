import Foundation

public enum DaymarkError: Error, LocalizedError, Sendable {
    case invalidDate, invalidTime, invalidName, invalidSnapshot, unsupportedSchema, unavailableGroup, ambiguousGroup
    public var errorDescription: String? {
        switch self {
        case .invalidDate: "日期无效"
        case .invalidTime: "时间无效"
        case .invalidName: "请输入 1–60 个字符的日子名称"
        case .invalidSnapshot: "日子数据格式不正确，原文件已保留"
        case .unsupportedSchema: "数据来自更新版本，请更新 Daymark 后再打开"
        case .unavailableGroup: "未获得共享容器权限，请保留小组件扩展并检查 SideStore 重签配置"
        case .ambiguousGroup: "发现多个可用共享容器，暂不写入，以免将数据存到不同位置"
        }
    }
}
extension CivilDate {
    public func resolved(in calendar: Calendar, time: ClockTime? = nil) throws -> Date {
        guard (1...9999).contains(year), (1...12).contains(month), (1...31).contains(day) else { throw DaymarkError.invalidDate }
        var utc = Calendar(identifier: .gregorian); utc.timeZone = TimeZone(secondsFromGMT: 0)!
        guard let check = utc.date(from: DateComponents(year: year, month: month, day: day)),
              utc.component(.year, from: check) == year, utc.component(.month, from: check) == month,
              utc.component(.day, from: check) == day else { throw DaymarkError.invalidDate }
        let clock = time ?? ClockTime(hour: 0, minute: 0)
        guard (0...23).contains(clock.hour), (0...59).contains(clock.minute) else { throw DaymarkError.invalidTime }
        guard let date = calendar.date(from: DateComponents(year: year, month: month, day: day, hour: clock.hour, minute: clock.minute)) else { throw DaymarkError.invalidDate }
        return date
    }
    public init(_ date: Date, calendar: Calendar = Calendar(identifier: .gregorian)) {
        self.init(year: calendar.component(.year, from: date), month: calendar.component(.month, from: date), day: calendar.component(.day, from: date))
    }
}
public enum DayCounter {
    public static func value(for day: DayRecord, now: Date = Date(), calendar: Calendar = .current) throws -> DayValue {
        var civil = Calendar(identifier: .gregorian); civil.timeZone = calendar.timeZone
        var target = try day.date.resolved(in: civil, time: day.time)
        if day.kind == .countdown && day.annual && day.calendarStyle == .lunar {
            target = try LunarCalendar.occurrence(of: target, near: now, time: day.time, zone: civil.timeZone)
        } else if day.kind == .countdown && day.annual {
            func occurrence(_ year: Int) throws -> Date {
                guard let monthStart = civil.date(from: DateComponents(year: year, month: day.date.month, day: 1)),
                      let range = civil.range(of: .day, in: .month, for: monthStart) else { throw DaymarkError.invalidDate }
                return try CivilDate(year: year, month: day.date.month, day: min(day.date.day, range.count)).resolved(in: civil, time: day.time)
            }
            let year = civil.component(.year, from: now)
            target = try occurrence(year)
            if civil.startOfDay(for: target) < civil.startOfDay(for: now) { target = try occurrence(year + 1) }
        }
        let isToday = day.kind == .countdown && civil.isDate(target, inSameDayAs: now) && (day.time == nil || now >= target)
        var raw: Double
        if day.time != nil { raw = target.timeIntervalSince(now) / 86400 }
        else { raw = Double(civil.dateComponents([.day], from: civil.startOfDay(for: now), to: civil.startOfDay(for: target)).day ?? 0) }
        if day.kind == .record { raw = min(0, raw) }
        let state: DayState = day.kind == .record ? .record : isToday ? .today : raw > 0 ? .countdown : .past
        let rounded = day.time == nil ? abs(raw).rounded() : (abs(raw) * 10).rounded() / 10
        let days = rounded == rounded.rounded() ? String(Int(rounded)) : String(format: "%.1f", locale: Locale(identifier: "en_US_POSIX"), rounded)
        let elapsedSeconds = target.timeIntervalSince(now)
        let minutes = day.time == nil ? abs(raw) * 1440
            : abs(day.kind == .record ? min(0, elapsedSeconds) : elapsedSeconds) / 60
        return DayValue(state: state, days: days, totalMinutes: Int(minutes.rounded(.down)))
    }
}
