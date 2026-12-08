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
    var detailedOverride: Bool? = nil
    var animateTimeChanges = false
    @Environment(\.accessibilityReduceMotion) private var reducedMotion
    private var numberAnimation: Animation? { animateTimeChanges && !reducedMotion ? .easeInOut(duration: 0.32) : nil }
    private var theme: CalendarTheme { day.appearance.theme }
    private var value: DayValue? { frozenValue ?? (try? DayCounter.value(for: day, now: endDate ?? now)) }
    private var precise: Bool { (detailedOverride ?? day.detailed) && day.time != nil }
    private var compactClock: Bool { density == .widget && precise }
    private var unitWidth: CGFloat { compactClock ? 12.5 : 14 }
    private var timeGap: CGFloat { compactClock ? 1.5 : 3 }
    private var glyphSpacing: CGFloat { compactClock ? 0.5 : 1 }
    private var ink: Color { Color(hex: day.appearance.resolvedForeground) }
    private func text(_ zh: String, _ en: String) -> String { l(zh, en, language: language) }
    var body: some View {
        Group {
            if theme == .classic {
                VStack(spacing: 0) {
                    Text(String(format: "%04d · %02d", day.date.year, day.date.month))
                        .font(.system(size: 12, weight: .semibold, design: .monospaced))
                        .foregroundStyle(day.appearance.foregroundOverride.map { Color(hex: $0) } ?? .white)
                        .frame(maxWidth: .infinity).frame(height: density == .regular ? 32 : 26)
                        .background(Color(hex: "BB3435"))
                    face.padding(.horizontal, density == .regular ? 20 : 16)
                        .padding(.vertical, 10)
                }
            } else {
                face
                    .padding(.horizontal, density == .regular ? 20 : 16)
                    .padding(.vertical, density == .compact ? 12 : density == .widget ? 16 : 20)
            }
        }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .foregroundStyle(ink).background { background.allowsHitTesting(false) }
            .clipShape(RoundedRectangle(cornerRadius: density == .widget ? 24 : 22, style: .continuous))
            .contentShape(RoundedRectangle(cornerRadius: density == .widget ? 24 : 22, style: .continuous))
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
    private var divider: some View {
        Rectangle().fill(ink.opacity(0.20)).frame(height: 0.5).accessibilityHidden(true)
    }
    @ViewBuilder private var face: some View {
        if density == .widget { widgetFace }
        else {
            VStack(alignment: .leading, spacing: 0) {
                alignedFace
                divider.padding(.top, density == .regular ? 10 : 8)
                Text(dateLabel).font(.system(size: 12, design: .monospaced))
                    .lineLimit(1).minimumScaleFactor(0.7).frame(height: density == .regular ? 28 : 22, alignment: .bottomLeading)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }
    /// Matching dividers and equal spacing frame the widget's count area.
    private var widgetFace: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(day.name).font(.system(size: 13)).lineLimit(1).truncationMode(.tail)
                .frame(maxWidth: .infinity, alignment: .leading)
            divider.padding(.vertical, 8)
            count(height: precise ? 30 : theme == .classic ? 36 : 42)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                .contentTransition(.identity)
                .animation(nil, value: value)
            divider.padding(.vertical, 8)
            Text(dateLabel).font(.system(size: 11, design: .monospaced))
                .lineLimit(1).minimumScaleFactor(0.7)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
    /// Keep the name centered beside an intrinsic-width, right-aligned time group.
    private var alignedFace: some View {
        GeometryReader { geometry in
            let gap: CGFloat = density == .widget ? 8 : 12
            let height: CGFloat = density == .regular ? 56 : 42
            let available = max(0, geometry.size.width * 0.73 - gap)
            let contentWidth = min(available, value.map { timeWidth($0, height: height) } ?? available)
            let countWidth = animateTimeChanges ? available : contentWidth
            HStack(alignment: .center, spacing: gap) {
                Text(day.name)
                    .font(.system(size: density == .widget ? 13 : density == .compact ? 16 : 18))
                    .lineLimit(2).truncationMode(.tail)
                    .frame(maxWidth: .infinity, alignment: .leading)
                count(height: height)
                    .frame(width: contentWidth)
                    .animation(numberAnimation, value: precise)
                    .frame(width: countWidth, alignment: .trailing)
            }.frame(width: geometry.size.width, height: geometry.size.height, alignment: .center)
        }.frame(maxHeight: .infinity)
    }
    @ViewBuilder private func count(height: CGFloat) -> some View {
        if let value {
            if value.state == .today {
                PixelTodayLabel(text: text("就是今天", "Today"), height: density == .regular ? 28 : 20)
            } else {
                VStack(alignment: .leading, spacing: 6) {
                    Text(direction).font(.system(size: density == .widget ? 11 : 12))
                        .frame(maxWidth: .infinity, alignment: .leading)
                    timeCount(value, height: height)
                }
            }
        } else { Text(text("日期暂不可用", "Date unavailable")).font(.caption) }
    }
    private func timeCount(_ value: DayValue, height: CGFloat) -> some View {
        let days = String(value.totalMinutes / 1440)
        let hours = String(value.totalMinutes % 1440 / 60)
        let minutes = String(value.totalMinutes % 60)
        let gap = timeGap
        let hoursWidth = numberWidth(hours, height: height)
        let minutesWidth = numberWidth(minutes, height: height)
        let naturalWidth = timeWidth(value, height: height)
        // Fit the widget's longest clock display without placing empty slots between its numbers.
        let fittingWidth = compactClock
            ? timeWidth(value, height: height, reserveClockWidth: true) : naturalWidth
        return GeometryReader { geometry in
            let scale = min(1, max(0, geometry.size.width) / fittingWidth)
            let tailWidth = hoursWidth + minutesWidth + unitWidth * 2 + gap * 4
            HStack(alignment: .lastTextBaseline, spacing: 0) {
                durationNumber(precise ? days : value.days, height: height * scale)
                Spacer().frame(width: gap * scale)
                durationUnit(text("天", "d"), width: unitWidth * scale, scale: scale)
                // Keep these views alive: reveal them by width, never opacity.
                HStack(alignment: .lastTextBaseline, spacing: gap * scale) {
                    Spacer().frame(width: 0)
                    durationNumber(hours, height: height * scale)
                    durationUnit(text("时", "h"), width: unitWidth * scale, scale: scale)
                    durationNumber(minutes, height: height * scale)
                    durationUnit(text("分", "m"), width: unitWidth * scale, scale: scale)
                }
                .frame(width: tailWidth * scale, alignment: .trailing)
                .frame(width: precise ? tailWidth * scale : 0, alignment: .trailing)
                .clipped()
            }
            .frame(width: naturalWidth * scale, alignment: .trailing)
            .frame(maxWidth: .infinity, maxHeight: .infinity,
                   alignment: animateTimeChanges ? .bottomTrailing : .bottomLeading)
            .animation(numberAnimation, value: precise)
            .animation(numberAnimation, value: value.totalMinutes)
        }.frame(height: height)
    }
    private func timeWidth(_ value: DayValue, height: CGFloat, reserveClockWidth: Bool = false) -> CGFloat {
        if value.state == .today { return density == .regular ? 150 : 110 }
        if !precise { return numberWidth(value.days, height: height) + unitWidth + timeGap }
        let days = numberWidth(String(value.totalMinutes / 1440), height: height)
        let hours = numberWidth(reserveClockWidth ? "00" : String(value.totalMinutes % 1440 / 60), height: height)
        let minutes = numberWidth(reserveClockWidth ? "00" : String(value.totalMinutes % 60), height: height)
        return days + hours + minutes + unitWidth * 3 + timeGap * 5
    }
    @ViewBuilder private func durationNumber(_ number: String, height: CGFloat) -> some View {
        if density == .widget {
            PixelDayNumber(text: number, glyphSpacing: glyphSpacing).fill(ink)
                .frame(width: numberWidth(number, height: height), height: height)
                .transition(.identity)
                .alignmentGuide(.lastTextBaseline) { $0[.bottom] }
        } else {
            RollingPixelNumber(text: number, ink: ink, height: height, animation: numberAnimation)
                .frame(width: numberWidth(number, height: height), height: height)
                .alignmentGuide(.lastTextBaseline) { $0[.bottom] }
        }
    }
    private func durationUnit(_ unit: String, width: CGFloat, scale: CGFloat) -> some View {
        Text(unit).font(.system(size: 12 * scale)).lineLimit(1).contentTransition(.identity)
            .frame(width: width, alignment: .leading)
    }
    private func numberWidth(_ number: String, height: CGFloat) -> CGFloat {
        PixelDayNumber.width(of: number, height: height, glyphSpacing: glyphSpacing)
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
        case .classic: Color(hex: "FFF9ED")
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

/// A single bounded tap surface for editor and detail previews.
struct CalendarBookButton<Content: View>: View {
    let height: CGFloat
    let enabled: Bool
    let action: () -> Void
    @ViewBuilder var content: Content
    var body: some View {
        Button(action: action) {
            Color.clear.frame(height: height)
                .overlay { content.allowsHitTesting(false) }
                .clipped().contentShape(Rectangle())
        }.buttonStyle(CalendarBookInteractionStyle()).disabled(!enabled)
            .accessibilityHint(enabled ? l("轻点切换天数与完整时间", "Tap to switch time format") : "")
    }
}

/// Cards retain their artwork both while pressed and when format switching is disabled.
/// PlainButtonStyle applies system feedback to the entire label, including its background.
private struct CalendarBookInteractionStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
    }
}

/// Pixel glyphs roll through a clipped window; no opacity transition is used.
private struct RollingPixelNumber: View {
    let text: String
    let ink: Color
    let height: CGFloat
    let animation: Animation?
    var body: some View {
        HStack(alignment: .bottom, spacing: height / 7) {
            ForEach(Array(text.enumerated()), id: \.offset) { _, character in
                ZStack {
                    PixelDayNumber(text: String(character)).fill(ink)
                        .id(character)
                        .transition(.asymmetric(insertion: .move(edge: .bottom), removal: .move(edge: .top)))
                }
                .frame(width: height / 7 * (character == "." ? 1 : 5), height: height)
                .clipped()
                .transition(.scale(scale: 0, anchor: .trailing))
            }
        }
        .animation(animation, value: text)
    }
}
