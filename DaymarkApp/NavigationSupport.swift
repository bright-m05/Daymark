import SwiftUI

/// Restores the system's cancellable edge-pop when using our shared custom bar.
struct NativeBackGesture: UIViewRepresentable {
    var backAttempt: (() -> Void)? = nil
    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        var backAttempt: (() -> Void)?
        func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
            if let backAttempt { backAttempt(); return false }
            return true
        }
    }
    func makeCoordinator() -> Coordinator { Coordinator() }
    final class ProbeView: UIView {
        var install: (() -> Void)?
        override func didMoveToWindow() { super.didMoveToWindow(); install?() }
        override func layoutSubviews() { super.layoutSubviews(); install?() }
    }
    func makeUIView(context: Context) -> ProbeView { ProbeView() }
    func updateUIView(_ view: ProbeView, context: Context) {
        context.coordinator.backAttempt = backAttempt
        let coordinator = context.coordinator
        view.install = { [weak view] in
            guard let view, view.window != nil else { return }
            var responder: UIResponder? = view
            while let current = responder {
                if let controller = current as? UIViewController, let navigation = controller.navigationController {
                    guard navigation.topViewController === controller else { break }
                    navigation.interactivePopGestureRecognizer?.isEnabled = navigation.viewControllers.count > 1
                    navigation.interactivePopGestureRecognizer?.delegate = coordinator
                    break
                }
                responder = current.next
            }
        }
        DispatchQueue.main.async { view.install?() }
    }

}
struct SecondaryScreen<Trailing: View, Content: View>: View {
    let parent: String
    var backAttempt: (() -> Void)? = nil
    @ViewBuilder var trailing: Trailing
    @ViewBuilder var content: Content
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        VStack(spacing: 0) {
            DayTopBar { BackControl(label: parent) { if let backAttempt { backAttempt() } else { dismiss() } } } trailing: { trailing }
            content.frame(maxWidth: .infinity, maxHeight: .infinity)
        }.background(DayDesign.canvas).navigationBarBackButtonHidden().background(NativeBackGesture(backAttempt: backAttempt))
    }
}
