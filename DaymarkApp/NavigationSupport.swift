import SwiftUI

/// One directional recognizer for the main area. Left drags remain available to
/// row actions; vertical scrolling and controls retain their own recognizers.
struct MainAreaPan: UIViewRepresentable {
    var enabled = true
    var allowLeft = false
    var changed: (CGFloat) -> Void
    var ended: (CGFloat, CGFloat, Bool) -> Void

    final class ProbeView: UIView {
        var install: (() -> Void)?
        override func didMoveToWindow() { super.didMoveToWindow(); install?() }
        override func layoutSubviews() { super.layoutSubviews(); install?() }
    }
    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        var owner: MainAreaPan
        weak var surface: UIView?
        var pan: UIPanGestureRecognizer!
        init(_ owner: MainAreaPan) { self.owner = owner; super.init(); pan = UIPanGestureRecognizer(target: self, action: #selector(handle)); pan.delegate = self; pan.maximumNumberOfTouches = 1 }
        func install(_ probe: UIView) {
            guard probe.window != nil else { return }
            var responder: UIResponder? = probe
            while let next = responder {
                if let controller = next as? UIViewController {
                    let navigation = controller.navigationController ?? (controller as? UINavigationController)
                    navigation?.interactivePopGestureRecognizer?.isEnabled = false
                    let target = controller.view!
                    if surface !== target { surface?.removeGestureRecognizer(pan); target.addGestureRecognizer(pan); surface = target }
                    return
                }
                responder = next.next
            }
        }
        func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
            guard owner.enabled else { return false }
            var view = touch.view
            while let current = view {
                if current is UITextField || current is UITextView || current is UISlider || current is UISwitch || current is UISegmentedControl || current is UIPickerView || current is UIDatePicker { return false }
                // SwiftUI's controls may host an invisible UIKit interaction view.
                let kind = String(describing: type(of: current))
                if kind.contains("Slider") || kind.contains("Picker") || kind.contains("TextField") || kind.contains("TextEditor") || kind.contains("Reorder") || kind.contains("Toggle") { return false }
                if current === surface { break }; view = current.superview
            }
            return true
        }
        func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
            let velocity = pan.velocity(in: surface)
            return owner.enabled && abs(velocity.x) > abs(velocity.y) * 1.35 && (owner.allowLeft ? velocity.x < 0 : velocity.x > 0)
        }
        func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool {
            // Scroll views must be allowed to reject the horizontal axis themselves.
            other.view is UIScrollView
        }
        @objc func handle() {
            let x = pan.translation(in: surface).x
            switch pan.state {
            case .began, .changed: owner.changed(x)
            case .ended, .cancelled, .failed: owner.ended(x, pan.velocity(in: surface).x, pan.state != .ended)
            default: break
            }
        }
    }
    func makeCoordinator() -> Coordinator { Coordinator(self) }
    func makeUIView(context: Context) -> ProbeView { ProbeView() }
    func updateUIView(_ view: ProbeView, context: Context) {
        context.coordinator.owner = self
        view.install = { [weak view, weak coordinator = context.coordinator] in if let view { coordinator?.install(view) } }
        DispatchQueue.main.async { view.install?() }
    }
    static func dismantleUIView(_ view: ProbeView, coordinator: Coordinator) { coordinator.surface?.removeGestureRecognizer(coordinator.pan) }
}

/// Captures the actual previous hosting controller, including its scroll position.
/// The stack itself remains owned by SwiftUI, including confirmation and dismiss.
struct ParentScreenPreview: UIViewRepresentable {
    final class Preview: UIView {
        override func didMoveToWindow() {
            super.didMoveToWindow()
            guard window != nil, subviews.isEmpty else { return }
            DispatchQueue.main.async { [weak self] in
                guard let self, self.subviews.isEmpty else { return }
                var responder: UIResponder? = self
                while let next = responder {
                    if let controller = next as? UIViewController, let navigation = controller.navigationController,
                       navigation.viewControllers.count > 1 {
                        let previous = navigation.viewControllers[navigation.viewControllers.count - 2].view!
                        previous.layoutIfNeeded()
                        guard let image = previous.snapshotView(afterScreenUpdates: false) else { return }
                        image.frame = self.bounds; image.autoresizingMask = [.flexibleWidth, .flexibleHeight]
                        self.addSubview(image); return
                    }
                    responder = next.next
                }
            }
        }
    }
    func makeUIView(context: Context) -> Preview { let view = Preview(); view.isUserInteractionEnabled = false; return view }
    func updateUIView(_ view: Preview, context: Context) {}
}

struct SecondaryScreen<Trailing: View, Content: View>: View {
    let parent: String
    var backAttempt: (() -> Void)? = nil
    @ViewBuilder var trailing: Trailing
    @ViewBuilder var content: Content
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduced
    @State private var progress: CGFloat = 0
    @State private var tracking = false
    @State private var settling = false
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                if tracking { ParentScreenPreview().ignoresSafeArea().accessibilityHidden(true) }
                VStack(spacing: 0) {
                    DayTopBar { BackControl(label: parent) { leave() } } trailing: { trailing }
                    content.frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                .background(DayDesign.canvas)
                .accessibilityIdentifier("secondary-screen-card")
                .clipShape(RoundedRectangle(cornerRadius: 40 * progress))
                .rotationEffect(.degrees(reduced ? 0 : 2.5 * progress))
                .offset(x: geometry.size.width * progress, y: reduced ? 0 : 20 * progress)
            }
            .background(DayDesign.canvas)
            .background(MainAreaPan(enabled: !settling, changed: { x in
                tracking = true; progress = min(1, max(0, x / geometry.size.width))
            }, ended: { x, velocity, cancelled in
                let complete = !cancelled && (progress + velocity * 0.18 / geometry.size.width > 0.45)
                settling = true
                // Confirmation always occurs with the editable page restored.
                let target: CGFloat = complete && backAttempt == nil ? 1 : 0
                withAnimation(reduced ? .easeOut(duration: 0.15) : .spring(duration: 0.38, bounce: 0.08), completionCriteria: .logicallyComplete) {
                    progress = target
                } completion: {
                    if complete {
                        if backAttempt != nil { leave() }
                        else { var transaction = Transaction(); transaction.disablesAnimations = true; withTransaction(transaction) { dismiss() } }
                    }
                    if target == 0 { tracking = false; settling = false }
                }
            }))
        }.navigationBarBackButtonHidden()
    }
    private func leave() {
        if let backAttempt { backAttempt(); return }
        guard !settling else { return }
        tracking = true; settling = true
        withAnimation(reduced ? .easeOut(duration: 0.15) : .spring(duration: 0.38, bounce: 0.08), completionCriteria: .logicallyComplete) {
            progress = 1
        } completion: {
            var transaction = Transaction(); transaction.disablesAnimations = true
            withTransaction(transaction) { dismiss() }
        }
    }
}

// A single avatar is painted above the screen surfaces. Slots supply geometry,
// keeping photos pickers and buttons at their real destinations and hittable.
enum AvatarSlot: Hashable { case sidebar, profile, toolbar }
struct AvatarAnchors: PreferenceKey {
    static var defaultValue: [AvatarSlot: Anchor<CGRect>] = [:]
    static func reduce(value: inout [AvatarSlot: Anchor<CGRect>], nextValue: () -> [AvatarSlot: Anchor<CGRect>]) { value.merge(nextValue(), uniquingKeysWith: { _, new in new }) }
}
struct SharedAvatarSlot: View {
    let slot: AvatarSlot
    let size: CGFloat
    var body: some View { Color.clear.frame(width: size, height: size).contentShape(Circle()).anchorPreference(key: AvatarAnchors.self, value: .bounds) { [slot: $0] } }
}
