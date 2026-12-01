import SwiftUI
import DaymarkCore

/// Shared by editor, detail and WidgetKit. No page-specific calendar variants.
struct CalendarBookView: View {
    let day: DayRecord
    var now: Date = Date()
    var assetDirectory: URL? = nil
    var language: AppLanguage = .system
    private var theme: CalendarTheme { day.appearance.theme }
    private var ink: Color {
        if theme == .custom || theme == .solid { return Color(hex: day.appearance.foreground) }
        return theme == .retro ? Color(hex: "634735") : theme == .classic ? Color(hex: "474A4D") : Color(hex: "365E99")
    }
    private var value: DayValue? { try? DayCounter.value(for: day, now: now) }
    private func text(_ zh: String, _ en: String) -> String { l(zh, en, language: language) }
    var body: some View {
        GeometryReader { geometry in
            let size = geometry.size
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 8) {
                    Text(day.name).lineLimit(1).minimumScaleFactor(0.7)
                    Spacer(minLength: 0)
                    if theme == .classic { Image(systemName: "calendar").font(.system(size: 12)) }
                }
                .font(.system(size: 15, weight: .regular))
                .padding(.horizontal, 16)
                .frame(height: size.height * 0.24)
                .background(header)
                Hairline()
                VStack(spacing: 6) {
                    Text(direction).font(.system(size: 12)).opacity(0.7)
                    if let value {
                        if value.state == .today { Text(text("就是今天", "Today")).font(.system(size: 20)) }
                        else {
                            HStack(alignment: .firstTextBaseline, spacing: 3) {
                                if day.detailed && day.time != nil {
                                    number(String(value.totalMinutes / 1440), unit: text("天", "d"), size: size.height * 0.26)
                                    number(String(value.totalMinutes % 1440 / 60), unit: text("时", "h"), size: size.height * 0.26)
                                    number(String(value.totalMinutes % 60), unit: text("分", "m"), size: size.height * 0.26)
                                } else { number(value.days, unit: text("天", "d"), size: size.height * 0.26) }
                            }.lineLimit(1).minimumScaleFactor(0.32).padding(.horizontal, 12)
                        }
                    } else { Text(text("日期暂不可用", "Date unavailable")).font(.caption) }
                }.frame(maxWidth: .infinity, maxHeight: .infinity)
                HStack {
                    Text(day.calendarStyle == .lunar ? text("农历", "Lunar") : "DAYMARK")
                    Spacer()
                    Image(systemName: day.kind == .record ? "sun.max" : "sparkle")
                }.font(.system(size: 10, weight: .medium)).tracking(1.5).opacity(0.65)
                    .padding(.horizontal, 16).frame(height: size.height * 0.15)
                    .overlay(alignment: .top) { Rectangle().fill(ink.opacity(0.15)).frame(height: 0.5).padding(.horizontal, 14) }
                    .background(ink.opacity(0.035))
            }
            .foregroundStyle(ink)
            .background { background }
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay { RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(ink.opacity(0.18), lineWidth: 0.7) }
            .overlay(alignment: .bottom) {
                if theme != .custom {
                    Capsule().fill(ink.opacity(0.12)).frame(height: 1).padding(.horizontal, 18).offset(y: -4)
                }
            }
        }.accessibilityElement(children: .combine).accessibilityIdentifier("calendar-book")
    }
    private func number(_ value: String, unit: String, size: CGFloat) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 2) {
            Text(value).font(.system(size: size, weight: .light, design: .rounded)).monospacedDigit()
            Text(unit).font(.system(size: 11))
        }
    }
    private var header: Color {
        theme == .classic ? Color(hex: "D7C7AC").opacity(0.35) : ink.opacity(theme == .retro ? 0.08 : 0.045)
    }
    @ViewBuilder private var background: some View {
        if theme == .custom, let photo = day.appearance.photo, let root = assetDirectory,
           let image = UIImage(contentsOfFile: root.appendingPathComponent(photo).path) {
            GeometryReader { proxy in Image(uiImage: image).resizable().scaledToFill().frame(width: proxy.size.width, height: proxy.size.height).clipped() }
        } else {
            (theme == .retro ? Color(hex: "EFE4D0") : theme == .classic ? Color(hex: "FFFCF5") : theme == .solid || theme == .custom ? Color(hex: day.appearance.background) : Color(hex: "F9FCFF"))
        }
        if theme == .minimal || theme == .retro {
            Canvas { context, canvas in
                var lines = Path()
                if theme == .minimal {
                    for x in stride(from: CGFloat(0), through: canvas.width, by: 10) { lines.move(to: CGPoint(x: x, y: 0)); lines.addLine(to: CGPoint(x: x, y: canvas.height)) }
                    for y in stride(from: CGFloat(0), through: canvas.height, by: 10) { lines.move(to: CGPoint(x: 0, y: y)); lines.addLine(to: CGPoint(x: canvas.width, y: y)) }
                } else {
                    for row in 0..<60 {
                        let y = CGFloat(row) * 6
                        lines.move(to: CGPoint(x: 0, y: y))
                        lines.addCurve(to: CGPoint(x: canvas.width, y: y + 3), control1: CGPoint(x: canvas.width * 0.33, y: y - CGFloat(row % 5) * 4), control2: CGPoint(x: canvas.width * 0.7, y: y + CGFloat(row % 7) * 3))
                    }
                }
                context.stroke(lines, with: .color(ink.opacity(theme == .retro ? 0.10 : 0.065)), lineWidth: 0.5)
            }.accessibilityHidden(true)
        }
    }
    private var direction: String {
        switch value?.state { case .countdown: text("还有", "Until"); case .record: text("已经", "Since"); case .past: text("过去", "Past"); default: " " }
    }
}
