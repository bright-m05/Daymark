import UIKit

/// Custom feedback supplements, rather than duplicates, native control feedback.
@MainActor
enum DayHaptics {
    enum Event { case snap, selection, success, warning, error }

    private static let impact = UIImpactFeedbackGenerator(style: .light)
    private static let selection = UISelectionFeedbackGenerator()
    private static let notification = UINotificationFeedbackGenerator()

    static func play(_ event: Event) {
        guard UserDefaults.standard.object(forKey: "daymark.haptics") as? Bool != false,
              UIApplication.shared.applicationState == .active else { return }
        switch event {
        case .snap: impact.impactOccurred()
        case .selection: selection.selectionChanged()
        case .success: notification.notificationOccurred(.success)
        case .warning: notification.notificationOccurred(.warning)
        case .error: notification.notificationOccurred(.error)
        }
    }
}
