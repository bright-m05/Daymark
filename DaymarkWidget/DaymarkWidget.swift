import SwiftUI
import WidgetKit
import DaymarkCore

struct DayEntry: TimelineEntry {
    let date: Date
    let day: DayRecord?
    let message: String?
    var language: AppLanguage = .system
}
struct DayProvider: AppIntentTimelineProvider {
    typealias Intent = SelectDayIntent
    func placeholder(in context: Context) -> DayEntry {
        DayEntry(date: .now, day: DayRecord(name: l("值得记住的日子", "A day to remember", language: .system), kind: .record, date: CivilDate(Date())), message: nil)
    }
    func snapshot(for configuration: SelectDayIntent, in context: Context) async -> DayEntry {
        read(configuration, acknowledge: false)
    }
    func timeline(for configuration: SelectDayIntent, in context: Context) async -> Timeline<DayEntry> {
        let current = read(configuration, acknowledge: true)
        guard let day = current.day else { return Timeline(entries: [current], policy: .after(current.date.addingTimeInterval(900))) }
        if day.time != nil {
            // Precomputed minute entries remain useful if iOS postpones our next invocation.
            let nextMinute = Date(timeIntervalSince1970: (floor(current.date.timeIntervalSince1970 / 60) + 1) * 60)
            let entries = [current] + (0..<60).map { DayEntry(date: nextMinute.addingTimeInterval(Double($0 * 60)), day: day, message: nil, language: current.language) }
            return Timeline(entries: entries, policy: .after(nextMinute.addingTimeInterval(3600)))
        }
        let tomorrow = Calendar.current.date(byAdding: .day, value: 1, to: Calendar.current.startOfDay(for: current.date)) ?? current.date.addingTimeInterval(86400)
        return Timeline(entries: [current, DayEntry(date: tomorrow, day: day, message: nil, language: current.language)], policy: .after(tomorrow))
    }
    private func read(_ configuration: SelectDayIntent, acknowledge: Bool) -> DayEntry {
        let now = Date()
        guard let store = SharedAccess.resolve().store else { return DayEntry(date: now, day: nil, message: l("打开 Daymark\n检查小组件连接", "Open Daymark\nand check the widget connection", language: .system)) }
        do {
            guard let snapshot = try store.load() else { return DayEntry(date: now, day: nil, message: l("打开 Daymark\n添加第一个日子", "Open Daymark\nand add your first day", language: .system)) }
            let chosen: DayRecord?
            let profile = snapshot.widgetProfiles.first { $0.id.uuidString == configuration.profile?.id }
            if configuration.profile != nil { chosen = profile.flatMap { p in snapshot.events.first { $0.id == p.dayID } } }
            else if let id = configuration.day?.id { chosen = snapshot.events.first { $0.id.uuidString == id } }
            else { chosen = snapshot.events.first { $0.id == snapshot.defaultDayID } ?? snapshot.events.first }
            if acknowledge { try? store.saveReceipt(WidgetReceipt(revision: snapshot.revision, dayID: chosen?.id, readAt: now)) }
            var displayed = chosen
            displayed?.detailed = configuration.detailed
            if let profile { displayed?.detailed = profile.detailed }
            return DayEntry(date: now, day: displayed, message: chosen == nil ? l("请在编辑小组件中\n选择一个日子", "Edit the widget\nto choose a day", language: snapshot.preferences.language) : nil, language: snapshot.preferences.language)
        } catch { return DayEntry(date: now, day: nil, message: l("数据暂不可用\n打开 Daymark 检查", "Data unavailable\nOpen Daymark to check", language: .system)) }
    }
}
struct DayWidgetView: View {
    let entry: DayEntry
    var body: some View {
        Group {
            if let day = entry.day {
                face(day)
            }
            else {
                VStack(spacing: 8) {
                    Image(systemName: "calendar").font(.title2)
                    Text(entry.message ?? "Daymark").font(.caption).multilineTextAlignment(.center)
                }.foregroundStyle(.secondary).frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .containerBackground(for: .widget) { Color(red: 0.985, green: 0.992, blue: 1) }
        .widgetURL(URL(string: entry.day.map { "daymark://day/" + $0.id.uuidString } ?? "daymark://widgets"))
    }
    private func face(_ day: DayRecord) -> some View {
        CalendarBookView(day: day, now: entry.date, assetDirectory: SharedAccess.resolve().directory?.appendingPathComponent("assets"), language: entry.language, density: .widget)
    }
}
@main
struct DaymarkWidget: Widget {
    let kind = "DaymarkDay"
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: kind, intent: SelectDayIntent.self, provider: DayProvider()) { entry in DayWidgetView(entry: entry) }
            .configurationDisplayName("Daymark")
            .description("Days since. Days until.")
            .supportedFamilies([.systemSmall])
            .contentMarginsDisabled()
    }
}
