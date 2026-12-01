import SwiftUI

/// Restores the system's cancellable edge-pop when using our shared custom bar.
struct NativeBackGesture: UIViewRepresentable {
    func makeUIView(context: Context) -> UIView { UIView() }
    func updateUIView(_ view: UIView, context: Context) {
        DispatchQueue.main.async {
            var responder: UIResponder? = view
            while let current = responder {
                if let controller = current as? UIViewController, let navigation = controller.navigationController {
                    navigation.interactivePopGestureRecognizer?.isEnabled = navigation.viewControllers.count > 1
                    navigation.interactivePopGestureRecognizer?.delegate = nil
                    break
                }
                responder = current.next
            }
        }
    }
}
struct SecondaryScreen<Trailing: View, Content: View>: View {
    let parent: String
    @ViewBuilder var trailing: Trailing
    @ViewBuilder var content: Content
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        VStack(spacing: 0) {
            DayTopBar { BackControl(label: parent) { dismiss() } } trailing: { trailing }
            content.frame(maxWidth: .infinity, maxHeight: .infinity)
        }.background(DayDesign.canvas).navigationBarBackButtonHidden().background(NativeBackGesture())
    }
}
