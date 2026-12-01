import SwiftUI
import DaymarkCore

func l(_ chinese: String, _ english: String, language: AppLanguage? = nil) -> String {
    let choice = language ?? AppLanguage(rawValue: UserDefaults.standard.string(forKey: "daymark.language") ?? "system") ?? .system
    let isEnglish = choice == .en || (choice == .system && !(Locale.preferredLanguages.first ?? "en").hasPrefix("zh"))
    return isEnglish ? english : chinese
}
enum DayDesign {
    static let accent = Color(hex: "5275AF")
    static let countdown = Color(hex: "AF825A")
    static let record = Color(hex: "527FA4")
    static let today = Color(hex: "789369")
    static let canvas = Color(uiColor: .systemGroupedBackground)
    static let paper = Color(uiColor: .secondarySystemGroupedBackground)
    static let motion = Animation.timingCurve(0.18, 0.8, 0.24, 1, duration: 0.48)
    static let spacing: CGFloat = 22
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
            .padding(.horizontal, 18).background(DayDesign.paper, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
}
struct Hairline: View {
    var body: some View { Rectangle().fill(Color.primary.opacity(0.08)).frame(height: 0.5).accessibilityHidden(true) }
}
struct SettingsRow<Content: View>: View {
    let title: String
    @ViewBuilder var content: Content
    var body: some View {
        HStack(spacing: 16) { Text(title).foregroundStyle(.primary); Spacer(minLength: 8); content }
            .font(.system(size: 16)).frame(minHeight: 60).contentShape(Rectangle())
    }
}
struct DayTopBar<Leading: View, Trailing: View>: View {
    @ViewBuilder var leading: Leading
    @ViewBuilder var trailing: Trailing
    var body: some View {
        HStack { leading; Spacer(minLength: 8); trailing }
            .font(.system(size: 16)).frame(height: 56).padding(.horizontal, 22)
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
