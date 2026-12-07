import UIKit

/// Custom feedback supplements, rather than duplicates, native control feedback.
@MainActor
enum DayHaptics {
    enum Event { case light, selection, success, warning, error }
    static func play(_ event: Event) {
        guard UserDefaults.standard.object(forKey: "daymark.haptics") as? Bool != false,
              UIApplication.shared.applicationState == .active else { return }
        switch event {
        case .light: UIImpactFeedbackGenerator(style: .light).impactOccurred()
        case .selection: UISelectionFeedbackGenerator().selectionChanged()
        case .success: UINotificationFeedbackGenerator().notificationOccurred(.success)
        case .warning: UINotificationFeedbackGenerator().notificationOccurred(.warning)
        case .error: UINotificationFeedbackGenerator().notificationOccurred(.error)
        }
    }
}
