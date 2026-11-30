import SwiftUI
import DaymarkCore

/// The same SwiftUI calendar face renders in the app and WidgetKit extension.
struct CalendarBookView: View {
    let day: DayRecord
    var now: Date = Date()
    private var ink: Color { Color(red: 0.21, green: 0.37, blue: 0.60) }
    private var value: DayValue? { try? DayCounter.value(for: day, now: now) }
    var body: some View {
        GeometryReader { geometry in
            let size = geometry.size
            VStack(alignment: .leading, spacing: 0) {
                Text(day.name)
                    .font(.system(size: 15, weight: .medium))
                    .lineLimit(1).minimumScaleFactor(0.75)
                    .padding(.horizontal, 14)
                    .frame(maxWidth: .infinity, minHeight: size.height * 0.24, alignment: .leading)
                    .background(ink.opacity(0.045))
                Rectangle().fill(ink.opacity(0.16)).frame(height: 0.5)
                VStack(spacing: 8) {
                    Text(direction).font(.system(size: 11)).foregroundStyle(ink.opacity(0.65))
                    if let value {
                        if value.state == .today {
                            Text("就是今天").font(.system(size: 20, weight: .regular))
                        } else if day.detailed && day.time != nil {
                            HStack(alignment: .firstTextBaseline, spacing: 4) {
                                timePart(value.totalMinutes / 1440, unit: "天")
                                timePart(value.totalMinutes % 1440 / 60, unit: "时")
                                timePart(value.totalMinutes % 60, unit: "分")
                            }.lineLimit(1).minimumScaleFactor(0.55)
                        } else {
                            HStack(alignment: .firstTextBaseline, spacing: 4) {
                                Text(value.days).font(.system(size: size.height * 0.27, weight: .light, design: .rounded)).monospacedDigit()
                                Text("天").font(.system(size: 11))
                            }.lineLimit(1).minimumScaleFactor(0.45)
                        }
                    } else { Text("日期暂不可用").font(.caption) }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background {
                    Canvas { context, canvas in
                        var grid = Path()
                        for x in stride(from: CGFloat(0), through: canvas.width, by: 8) { grid.move(to: CGPoint(x: x, y: 0)); grid.addLine(to: CGPoint(x: x, y: canvas.height)) }
                        for y in stride(from: CGFloat(0), through: canvas.height, by: 8) { grid.move(to: CGPoint(x: 0, y: y)); grid.addLine(to: CGPoint(x: canvas.width, y: y)) }
                        context.stroke(grid, with: .color(ink.opacity(0.07)), lineWidth: 0.5)
                    }.accessibilityHidden(true)
                }
                Text(dateLabel).font(.system(size: 10)).foregroundStyle(ink.opacity(0.65))
                    .lineLimit(1).minimumScaleFactor(0.7)
                    .frame(maxWidth: .infinity).padding(.vertical, 9)
                    .overlay(alignment: .top) { Rectangle().fill(ink.opacity(0.14)).frame(height: 0.5).padding(.horizontal, 12) }
            }
            .foregroundStyle(ink)
            .background(Color(red: 0.985, green: 0.992, blue: 1))
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay { RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(ink.opacity(0.2), lineWidth: 0.7) }
        }
        .accessibilityElement(children: .combine)
    }
    private func timePart(_ number: Int, unit: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 1) {
            Text(number.formatted()).font(.system(size: 25, weight: .light, design: .rounded)).monospacedDigit()
            Text(unit).font(.system(size: 10))
        }
    }
    private var direction: String {
        switch value?.state {
        case .countdown: "还有"
        case .record: "已经"
        case .past: "过去"
        case .today, nil: " "
        }
    }
    private var dateLabel: String {
        let d = day.date
        let clock = day.time.map { String(format: " · %02d:%02d", $0.hour, $0.minute) } ?? ""
        return "\(d.year)年\(d.month)月\(d.day)日" + clock + (day.annual ? " · 每年" : "")
    }
}
