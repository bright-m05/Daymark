#if DEBUG
import SwiftUI
import DaymarkCore

/// Native shared-component evidence only. This is not a WidgetKit extension host.
/// This route deliberately has no DayStore and never seeds or changes user data.
struct DesignAcceptanceGallery: View {
    @State private var index = 0
    private let states = ["record-128", "countdown-24", "today", "zero", "precise"]
    private let densities = ["regular", "compact", "widget"]
    private let themes: [CalendarTheme] = [.classic, .retro, .minimal, .solid, .custom]
    private let twoDigitHourIndex = 20
    private var caseID: String {
        if index == twoDigitHourIndex { return "widget-precise-two-digit-hour" }
        return index < 15 ? "\(densities[index / 5])-\(states[index % 5])" : "widget-theme-\(themes[index - 15].rawValue)"
    }
    private var reference: Date {
        Calendar(identifier: .gregorian).date(from: DateComponents(year: 2026, month: 12, day: 4, hour: 12, minute: 34))!
    }
    private var sample: DayRecord {
        let twoDigitHour = index == twoDigitHourIndex
        let state = twoDigitHour ? 4 : index < 15 ? index % 5 : 0
        let calendar = Calendar(identifier: .gregorian)
        let offset = state == 0 || state == 4 ? -128 : state == 1 ? 24 : 0
        let start = calendar.date(byAdding: .day, value: offset, to: reference)!
        let names = ["开始跑步", "下一次旅行", "就是今天", "从今天开始", "给未来的自己留下一段值得记住的时光"]
        var day = DayRecord(name: names[state], kind: state == 1 || state == 2 ? .countdown : .record,
                            date: CivilDate(start, calendar: calendar),
                            time: state == 4 ? ClockTime(hour: twoDigitHour ? 2 : 8, minute: 5) : nil,
                            detailed: state == 4)
        day.appearance.theme = index < 15 || twoDigitHour ? .minimal : themes[index - 15]
        if day.appearance.theme == .solid {
            day.appearance.background = "283E34"
            day.appearance.foreground = "F4F4E9"
        }
        // A bundled fixture exercises the same real file-reading path as a user photo.
        if day.appearance.theme == .custom {
            day.appearance.background = "E4EDF8"
            day.appearance.foreground = "FFFFFF"
            day.appearance.photo = "PreviewTrail.jpg"
        }
        return day
    }
    var body: some View {
        VStack(spacing: 16) {
            Text("日历样式").dayText(.body)
            Text(caseID).dayText(.caption).accessibilityIdentifier("acceptance-case")
            Text("2026-12-04 12:34 · 本地时间").dayText(.caption).foregroundStyle(.secondary)
            ScrollView {
                VStack(spacing: 24) {
                    if index >= 15 || index / 5 == 2 {
                        CalendarBookView(day: sample, now: reference, assetDirectory: Bundle.main.bundleURL, language: .zh, density: .widget)
                            .frame(width: 170, height: 170)
                    } else if index / 5 == 1 {
                        CalendarBookView(day: sample, now: reference, assetDirectory: Bundle.main.bundleURL, language: .zh, density: .compact)
                            .frame(height: sample.time != nil ? 156 : 128)
                    } else {
                        CalendarBookView(day: sample, now: reference, assetDirectory: Bundle.main.bundleURL, language: .zh, density: .regular)
                            .frame(height: sample.detailed ? 208 : 184)
                    }
                    Text("共享 SwiftUI 组件；非桌面 WidgetKit 运行截图")
                        .dayText(.caption).foregroundStyle(.secondary)
                    if index == 19 {
                        Text("自定义主题：随测试包提供的照片素材")
                            .dayText(.caption).foregroundStyle(.secondary)
                    }
                }.padding(.vertical, 16).frame(maxWidth: .infinity)
            }
            Button("下一项") { index += 1 }
                .frame(minHeight: 44).disabled(index == twoDigitHourIndex)
                .accessibilityIdentifier("acceptance-next")
        }
        .padding(24).background(DayDesign.paper)
    }
}
#endif
