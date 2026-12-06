import SwiftUI
import DaymarkCore

func l(_ chinese: String, _ english: String, language: AppLanguage? = nil) -> String {
    let choice = language ?? AppLanguage(rawValue: UserDefaults.standard.string(forKey: "daymark.language") ?? "system") ?? .system
    let isEnglish = choice == .en || (choice == .system && !(Locale.preferredLanguages.first ?? "en").hasPrefix("zh"))
    return isEnglish ? english : chinese
}
enum DayDesign {
    static let ink = adaptive(0x191919, 0xF5F4EF)
    static let onInk = adaptive(0xFFFFFF, 0x151515)
    static let accentSolid = Color(hex: "6265AE")
    static let accent = adaptive(0x6265AE, 0xB1AFF8)
    static let onAccent = adaptive(0xFFFFFF, 0x19182A)
    static let countdown = adaptive(0xAF825A, 0xD5AC87)
    static let record = adaptive(0x527FA4, 0x92B8D5)
    static let today = adaptive(0x789369, 0xA5BE97)
    static let canvas = adaptive(0xF4F4F1, 0x111111)
    static let paper = adaptive(0xFFFFFF, 0x1D1D20)
    static let selected = adaptive(0xE8E7F5, 0x302E46)
    static let pinned = adaptive(0xF4F3F9, 0x262530)
    static let separator = adaptive(0xD7D7D0, 0x36363A)
    /// Card theme colors need a separate contrast check when drawn on the app surface.
    static func readableText(_ hex: String, on background: Color = canvas) -> Color {
        Color(uiColor: UIColor { traits in
            let foreground = UIColor(Color(hex: hex)).resolvedColor(with: traits)
            let surface = UIColor(background).resolvedColor(with: traits)
            func luminance(_ color: UIColor) -> CGFloat {
                var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
                color.getRed(&r, green: &g, blue: &b, alpha: &a)
                func linear(_ c: CGFloat) -> CGFloat { c <= 0.04045 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4) }
                return 0.2126 * linear(r) + 0.7152 * linear(g) + 0.0722 * linear(b)
            }
            let first = luminance(foreground), second = luminance(surface)
            let contrast = (max(first, second) + 0.05) / (min(first, second) + 0.05)
            return contrast >= 4.5 ? foreground : UIColor(ink).resolvedColor(with: traits)
        })
    }
    static let cardRadius: CGFloat = 24
    static let rowHeight: CGFloat = 64
    private static func adaptive(_ light: UInt32, _ dark: UInt32) -> Color {
        Color(uiColor: UIColor { traits in
            let value = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: CGFloat((value >> 16) & 255) / 255, green: CGFloat((value >> 8) & 255) / 255, blue: CGFloat(value & 255) / 255, alpha: 1)
        })
    }
    static let motion = Animation.timingCurve(0.18, 0.8, 0.24, 1, duration: 0.48)
    static let spacing: CGFloat = 18
    static func color(_ state: DayState) -> Color {
        switch state { case .countdown, .past: countdown; case .record: record; case .today: today }
    }
}
extension Color {
    init(hex: String) {
        let value = UInt64(hex, radix: 16) ?? 0x365E99
        self.init(red: Double((value >> 16) & 255) / 255, green: Double((value >> 8) & 255) / 255, blue: Double(value & 255) / 255)
    }
    var rgbHex: String {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        UIColor(self).getRed(&r, green: &g, blue: &b, alpha: &a)
        return String(format: "%02X%02X%02X", Int(r * 255), Int(g * 255), Int(b * 255))
    }
}
struct PaperGroup<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        VStack(spacing: 0) { content }
            .overlay(alignment: .top) { Hairline() }
            .overlay(alignment: .bottom) { Hairline() }
    }
}
struct Hairline: View {
    var body: some View { Rectangle().fill(DayDesign.separator).frame(height: 0.5).accessibilityHidden(true) }
}
struct SettingsRow<Content: View>: View {
    let title: String
    var subtitle: String? = nil
    @ViewBuilder var content: Content
    var body: some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title).foregroundStyle(.primary)
                if let subtitle { Text(subtitle).dayText(.caption).foregroundStyle(.secondary).lineLimit(1).truncationMode(.tail) }
            }
            Spacer(minLength: 8)
            content
        }
            .dayText(.body).padding(.vertical, 10).frame(minHeight: DayDesign.rowHeight).contentShape(Rectangle())
    }
}
struct DayTopBar<Leading: View, Trailing: View>: View {
    @ViewBuilder var leading: Leading
    @ViewBuilder var trailing: Trailing
    var body: some View {
        HStack { leading; Spacer(minLength: 8); trailing.buttonStyle(TopBarActionStyle()) }
            .dayText(.body).buttonStyle(.plain).frame(height: 56).padding(.horizontal, DayDesign.spacing)
            .background(DayDesign.canvas)
    }
}
struct BackControl: View {
    let label: String
    var action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack(spacing: 5) { Image(systemName: "chevron.left").font(.system(size: 19, weight: .regular)); Text(label) }
                .frame(minHeight: 44)
        }.buttonStyle(.plain).accessibilityIdentifier("back")
    }
}
struct AvatarView: View {
    var file: URL?
    var size: CGFloat = 44
    var body: some View {
        Group {
            if let file, let image = UIImage(contentsOfFile: file.path) { Image(uiImage: image).resizable().scaledToFill() }
            else { Image(systemName: "person.crop.circle.fill").resizable().scaledToFit().foregroundStyle(DayDesign.accent.opacity(0.65)) }
        }.frame(width: size, height: size).background(DayDesign.accent.opacity(0.08), in: Circle()).clipShape(Circle())
    }
}

// App typography scales with the user's preferred text size. Calendar artwork
// keeps its own proportional typography because it also renders inside widgets.
enum DayTextRole {
    case body, secondary, caption, navigation, title
    var size: CGFloat { switch self { case .body: 16; case .secondary: 14; case .caption: 12; case .navigation: 15; case .title: 18 } }
    var relativeTo: Font.TextStyle { switch self { case .caption: .caption; case .secondary: .subheadline; case .title: .headline; default: .body } }
}
private struct DayTextModifier: ViewModifier {
    @ScaledMetric private var size: CGFloat
    init(_ role: DayTextRole) { _size = ScaledMetric(wrappedValue: role.size, relativeTo: role.relativeTo) }
    func body(content: Content) -> some View { content.font(.system(size: size, weight: .regular)) }
}
extension View {
    func dayText(_ role: DayTextRole) -> some View { modifier(DayTextModifier(role)) }
}
struct RowChevron: View {
    var body: some View {
        Image(systemName: "chevron.right").font(.system(size: 14, weight: .regular)).foregroundStyle(.tertiary).accessibilityHidden(true)
    }
}
struct GroupCaption: View {
    let title: String
    init(_ title: String) { self.title = title }
    var body: some View {
        Text(title).dayText(.caption).foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, alignment: .leading).padding(.vertical, 16)
            .accessibilityAddTraits(.isHeader)
    }
}
struct DayEmptyState: View {
    var title: String = l("从一个日子开始", "Start with a day")
    var message: String = l("记录走过的时光，期待下一次相遇。", "Remember a moment. Look forward to the next.")
    var body: some View {
        VStack(spacing: 14) {
            Image(systemName: "calendar").font(.system(size: 28, weight: .light))
                .foregroundStyle(DayDesign.accent).frame(width: 72, height: 72)
                .background(DayDesign.selected, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                .accessibilityHidden(true)
            Text(title).dayText(.title)
            Text(message)
                .dayText(.secondary).foregroundStyle(.secondary).multilineTextAlignment(.center)
        }.padding(32).frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

private struct TopBarActionStyle: ButtonStyle {
    @Environment(\.isEnabled) private var enabled
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
            .opacity(!enabled ? 0.35 : configuration.isPressed ? 0.65 : 1)
    }
}

struct BrandLockup: View {
    var fontSize: CGFloat = 28
    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Text("daymark").font(.system(size: fontSize, weight: .semibold)).tracking(-1)
            DaymarkEmblem().fill(DayDesign.accent).frame(width: fontSize * 0.7, height: fontSize * 0.7)
        }.accessibilityElement(children: .ignore).accessibilityLabel("Daymark")
    }
}
extension Date {
    static var daymarkMinute: Date { Date(timeIntervalSince1970: floor(Date().timeIntervalSince1970 / 60) * 60) }
}

/// One edge treatment for every moving screen surface, including drawer and back navigation.
struct ScreenCardEdge: ViewModifier {
    var cornerRadius: CGFloat
    var exposure: CGFloat
    @Environment(\.colorScheme) private var colorScheme
    private var dark: Bool { colorScheme == .dark }
    func body(content: Content) -> some View {
        content
            .overlay {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(.white.opacity(dark ? 0.20 * min(1, max(0, exposure)) : 0), lineWidth: 1)
                    .allowsHitTesting(false).accessibilityHidden(true)
            }
            .shadow(color: .black.opacity(dark ? 0.55 : 0.12), radius: 14, x: -3, y: 5)
            .shadow(color: .white.opacity(dark ? 0.06 * min(1, max(0, exposure)) : 0), radius: 8)
    }
}
