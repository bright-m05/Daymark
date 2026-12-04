import SwiftUI
import DaymarkCore

enum CalendarBookDensity { case regular, compact, widget }

/// One face and appearance model across editing, details and the actual extension.
struct CalendarBookView: View {
    let day: DayRecord
    var now: Date = Date()
    var assetDirectory: URL? = nil
    var language: AppLanguage = .system
    var density: CalendarBookDensity = .regular
    var endDate: Date? = nil
    var frozenValue: DayValue? = nil
    var calendar: Calendar = Calendar(identifier: .gregorian)
    private var theme: CalendarTheme { day.appearance.theme }
    private var value: DayValue? { frozenValue ?? (try? DayCounter.value(for: day, now: endDate ?? now)) }
    private var precise: Bool { day.detailed && day.time != nil }
    private var ink: Color {
        switch theme {
        case .classic: DayDesign.ink
        case .retro: Color(hex: "FFF1DF")
        case .minimal: Color(hex: "45667B")
        case .solid, .custom: Color(hex: day.appearance.foreground)
        }
    }
    private func text(_ zh: String, _ en: String) -> String { l(zh, en, language: language) }
    var body: some View {
        face
            .padding(.horizontal, density == .regular ? 20 : 16)
            .padding(.vertical, density == .compact ? 12 : density == .widget ? 16 : 20)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .foregroundStyle(ink).background { background }
            .clipShape(RoundedRectangle(cornerRadius: density == .widget ? 24 : 22, style: .continuous))
            .accessibilityElement(children: .ignore).accessibilityLabel(spokenValue)
            .accessibilityIdentifier("calendar-book")
    }
    private var spokenValue: String {
        let duration: String
        if value?.state == .today { duration = text("就是今天", "Today") }
        else if precise, let value { duration = "\(value.totalMinutes / 1440)" + text("天", " days") + " \(value.totalMinutes % 1440 / 60)" + text("时", " hours") + " \(value.totalMinutes % 60)" + text("分", " minutes") }
        else { duration = (value?.days ?? "—") + text("天", " days") }
        return day.name + ", " + direction + " " + duration + ", " + dateLabel
    }
    private var face: some View {
        VStack(alignment: .leading, spacing: 0) {
            if density == .compact { compactFace }
            else { regularFace }
            Rectangle().fill(ink.opacity(0.20)).frame(height: 0.5).padding(.top, 10)
            Text(dateLabel).font(.system(size: density == .widget ? 11 : 12, design: .monospaced))
                .lineLimit(1).minimumScaleFactor(0.7).frame(height: 28, alignment: .bottomLeading)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
    private var compactFace: some View {
        HStack(alignment: .lastTextBaseline, spacing: 16) {
            Text(day.name).font(.system(size: 16)).lineLimit(1).truncationMode(.tail)
                .frame(maxWidth: .infinity, alignment: .leading)
            count(height: 42).fixedSize(horizontal: false, vertical: true)
        }.frame(maxHeight: .infinity)
    }
    private var regularFace: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(day.name).font(.system(size: density == .widget ? 13 : 18)).lineLimit(1).truncationMode(.tail).padding(.bottom, 8)
            count(height: density == .widget ? (precise ? 33 : 42) : 56)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        }
    }
    @ViewBuilder private func count(height: CGFloat) -> some View {
        if let value {
            if value.state == .today {
                HStack(spacing: 12) {
                    DaymarkEmblem().fill(ink).frame(width: 42, height: 42)
                    Text(text("就是今天", "Today")).font(.system(size: 20))
                }
            } else {
                VStack(alignment: .leading, spacing: 6) {
                    Text(direction).font(.system(size: density == .widget ? 11 : 12))
                    HStack(alignment: .bottom, spacing: 6) {
                        let number = precise ? String(value.totalMinutes / 1440) : value.days
                        PixelDayNumber(text: number).fill(ink)
                            .frame(width: min(numberWidth(number, height: height), density == .widget ? 120 : density == .compact ? 150 : 270), height: height)
                        Text(text("天", "d")).font(.system(size: 12)).padding(.bottom, 1)
                    }
                    if precise {
                        Text("\(value.totalMinutes % 1440 / 60) " + text("时", "h") + "  \(value.totalMinutes % 60) " + text("分", "m"))
                            .font(.system(size: 16, design: .monospaced)).lineLimit(1)
                    }
                }
            }
        } else { Text(text("日期暂不可用", "Date unavailable")).font(.caption) }
    }
    private func numberWidth(_ number: String, height: CGFloat) -> CGFloat {
        CGFloat(number.reduce(0) { $0 + ($1 == "." ? 2 : 6) } - 1) * height / 7
    }
    private var dateLabel: String {
        let d = day.date
        let first = String(format: "%04d.%02d.%02d", d.year, d.month, d.day)
        guard let endDate else { return first }
        let end = CivilDate(endDate, calendar: calendar)
        return first + " — " + String(format: "%04d.%02d.%02d", end.year, end.month, end.day)
    }
    @ViewBuilder private var background: some View {
        switch theme {
        case .classic: DayDesign.paper
        case .solid: Color(hex: day.appearance.background)
        case .retro:
            GeometryReader { g in Image("WalnutTexture").resizable().scaledToFill().frame(width: g.size.width, height: g.size.height).clipped() }
            Color(hex: "76513A").opacity(0.70)
        case .custom:
            if let photo = day.appearance.photo, let root = assetDirectory,
               let image = UIImage(contentsOfFile: root.appendingPathComponent(photo).path) {
                GeometryReader { g in Image(uiImage: image).resizable().scaledToFill().frame(width: g.size.width, height: g.size.height).clipped() }
                LinearGradient(colors: [.black.opacity(0.40), .black.opacity(0.15), .black.opacity(0.45)], startPoint: .topLeading, endPoint: .bottomTrailing)
            } else { Color(hex: day.appearance.background) }
        case .minimal:
            Color(hex: "F0F6FA")
            Canvas { context, size in
                var path = Path()
                for x in stride(from: CGFloat(0), through: size.width, by: 12) { path.move(to: CGPoint(x: x,y: 0)); path.addLine(to: CGPoint(x: x,y: size.height)) }
                for y in stride(from: CGFloat(0), through: size.height, by: 12) { path.move(to: CGPoint(x: 0,y: y)); path.addLine(to: CGPoint(x: size.width,y: y)) }
                context.stroke(path, with: .color(Color(hex: "45667B").opacity(0.14)), lineWidth: 0.5)
            }.accessibilityHidden(true)
        }
    }
    private var direction: String {
        switch value?.state { case .countdown: text("还有", "Until"); case .record: text("已经", "Since"); case .past: text("过去", "Past"); default: "" }
    }
}
