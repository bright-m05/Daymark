import SwiftUI
import DaymarkCore

/// Calendar month buckets, bounded to 140 visible cells for a stable rendering cost.
struct DayHistoryGrid: View {
    let day: DayRecord
    var now: Date = Date()
    var archived = false
    var frozenDays: Int? = nil
    var calendar: Calendar = Calendar(identifier: .gregorian)
    private var dates: [Date] {
        guard day.kind == .record, let value = try? DayCounter.value(for: day, now: now) else { return [] }
        let count = min(140, frozenDays ?? value.totalMinutes / 1440)
        return (0..<count).compactMap { calendar.date(byAdding: .day, value: $0 - count + 1, to: now) }
    }
    private var months: [[Date]] {
        var result: [[Date]] = []
        for date in dates {
            if let last = result.last?.last, calendar.isDate(last, equalTo: date, toGranularity: .month) { result[result.count - 1].append(date) }
            else { result.append([date]) }
        }
        return result
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if dates.isEmpty {
                HStack(spacing: 8) { DaymarkEmblem().fill(DayDesign.accent).frame(width: 12, height: 12); Text(day.kind == .record ? l("开始日期", "Start date") : l("目标日期", "Target date")).dayText(.caption).foregroundStyle(.secondary) }
            } else {
                ViewThatFits(in: .horizontal) { grid(cell: 8, gap: 12); grid(cell: 6, gap: 10) }
                HStack {
                    Text(l("每格一天", "One square, one day"))
                    Spacer(minLength: 4)
                    DaymarkEmblem().fill(DayDesign.accent).frame(width: 10, height: 10)
                    Text((archived ? l("终点 · ", "Ended · ") : l("今天 · ", "Today · ")) + label(now, format: "MM.dd"))
                }.dayText(.caption).foregroundStyle(.secondary)
            }
        }.accessibilityElement(children: .ignore)
            .accessibilityLabel(l("最近记录的天数：", "Recent recorded days: ") + String(dates.count))
    }
    private func label(_ date: Date, format: String) -> String {
        let formatter = DateFormatter()
        formatter.calendar = calendar
        formatter.timeZone = calendar.timeZone
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = format
        return formatter.string(from: date)
    }
    private func grid(cell: CGFloat, gap: CGFloat) -> some View {
        HStack(alignment: .top, spacing: gap) {
            ForEach(Array(months.enumerated()), id: \.offset) { _, month in
                VStack(alignment: .leading, spacing: 8) {
                    Text(label(month[0], format: "MM")).font(.system(size: 12, design: .monospaced)).foregroundStyle(.secondary)
                    HStack(alignment: .top, spacing: 2) {
                        ForEach(0..<((month.count + 6) / 7), id: \.self) { column in
                            VStack(spacing: 4) {
                                ForEach(0..<min(7, month.count - column * 7), id: \.self) { row in
                                    let isLast = month[column * 7 + row] == dates.last
                                    Rectangle().fill(isLast ? DayDesign.accent : Color(hex: "8588AA"))
                                        .frame(width: cell, height: cell)
                                        .overlay { if isLast { Rectangle().stroke(DayDesign.ink, lineWidth: 1) } }
                                }
                            }
                        }
                    }
                }.frame(minWidth: cell == 8 ? 32 : 26, alignment: .leading)
            }
        }
    }
}
