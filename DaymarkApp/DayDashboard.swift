import SwiftUI
import DaymarkCore

/// One filter model controls both the visible list and its focus card.
enum DayListFilter: String, CaseIterable {
    case all, countdown, record
    var title: String {
        switch self { case .all: l("全部", "All"); case .countdown: l("倒数日", "Until"); case .record: l("记录日", "Since") }
    }
    func includes(_ day: DayRecord) -> Bool {
        self == .all || (self == .countdown ? day.kind == .countdown : day.kind == .record)
    }
}

struct DayFilterBar: View {
    @Binding var selection: DayListFilter
    let days: [DayRecord]
    @Environment(\.accessibilityReduceMotion) private var reduced
    @Namespace private var indicator
    var body: some View {
        HStack {
            Text(l("日子", "Days") + " " + String(days.filter(selection.includes).count)).dayText(.caption).foregroundStyle(.secondary)
            Spacer()
            Menu {
                ForEach(DayListFilter.allCases, id: \.self) { filter in
                    Button {
                        guard selection != filter else { return }
                        selection = filter
                    } label: { Text(filter.title) }
                        .accessibilityIdentifier("filter-" + filter.rawValue)
                }
            } label: { HStack(spacing: 6) { Text(selection.title); Image(systemName: "chevron.down").font(.system(size: 10)) }.dayText(.caption).frame(minHeight: 44) }
                .accessibilityIdentifier("filter-menu")
        }
    }
}

struct DayFocusCard: View {
    @Environment(\.colorScheme) private var colorScheme
    let day: DayRecord
    let now: Date
    let action: () -> Void
    private var value: DayValue? { try? DayCounter.value(for: day, now: now) }
    private var countColor: Color { DayDesign.focusCount(day.appearance.resolvedForeground, in: colorScheme) }
    private var direction: String {
        switch value?.state { case .record: l("已经", "Since"); case .past: l("过去", "Past"); case .countdown: l("还有", "Until"); default: l("这一刻", "This moment") }
    }
    private var numberWidth: CGFloat {
        let columns = (value?.days ?? "0").reduce(0) { result, character in
            result + (character == "." ? 3 : 6)
        } - 1
        return min(240, CGFloat(columns) * 66 / 7)
    }
    private var spokenValue: String {
        if value?.state == .today { return l("就是今天", "Today") }
        return direction + " " + (value?.days ?? "—") + l(" 天", " days")
    }
    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 16) {
                Text(now.formatted(.dateTime.year().month(.wide))).dayText(.caption).foregroundStyle(.secondary)
                HStack {
                    ForEach(0..<7, id: \.self) { index in
                        let cal = Calendar.current
                        let week = cal.dateInterval(of: .weekOfYear, for: now)?.start ?? now
                        let date = cal.date(byAdding: .day, value: index, to: week) ?? now
                        VStack(spacing: 8) {
                            Text(date.formatted(.dateTime.weekday(.narrow))).dayText(.caption).foregroundStyle(.secondary)
                            Text(date.formatted(.dateTime.day(.twoDigits))).font(.system(size: 16, design: .monospaced))
                            Rectangle().fill(cal.isDateInToday(date) ? DayDesign.accent : .clear).frame(width: 6, height: 6)
                        }.frame(maxWidth: .infinity)
                    }
                }.padding(.bottom, 8)
                Text(day.name).font(.system(size: 20, weight: .medium)).foregroundStyle(DayDesign.ink).lineLimit(1).truncationMode(.tail)
                Text(direction).dayText(.caption).foregroundStyle(.secondary)
                if let value {
                    if value.state == .today { PixelTodayLabel(text: l("就是今天", "Today"), height: 42).foregroundStyle(countColor).frame(height: 77, alignment: .bottomLeading) }
                    else {
                        HStack(alignment: .bottom, spacing: 8) {
                            PixelDayNumber(text: value.days).fill(countColor).frame(width: min(290, numberWidth * 77 / 66), height: 77)
                            Text(l("天", "d")).dayText(.body).foregroundStyle(countColor)
                        }
                    }
                }
                if day.kind == .record { DayHistoryGrid(day: day, now: now).padding(.top, 8) }
            }.foregroundStyle(DayDesign.ink).frame(maxWidth: .infinity, alignment: .leading).padding(.vertical, 12).contentShape(Rectangle())
        }.buttonStyle(.plain).accessibilityElement(children: .ignore)
            .accessibilityLabel(day.name + ", " + spokenValue).accessibilityAction { action() }.accessibilityAddTraits(.isButton).accessibilityIdentifier("focus-day")
    }
}

struct DayCardPressStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduced
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.scaleEffect(configuration.isPressed && !reduced ? 0.985 : 1)
            .animation(.easeOut(duration: 0.16), value: configuration.isPressed)
    }
}
