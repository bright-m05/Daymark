import SwiftUI

/// Cache a rendered frame while each hosting controller is still onscreen.
/// UIKit lifecycle callbacks run before a push removes the previous view.
@MainActor
private final class NavigationFrameCache {
    static let shared = NavigationFrameCache()
    final class Frame: NSObject {
        let image: UIImage
        let windowFrame: CGRect
        init(image: UIImage, windowFrame: CGRect) { self.image = image; self.windowFrame = windowFrame }
    }
    private let images = NSMapTable<UIViewController, Frame>(keyOptions: .weakMemory, valueOptions: .strongMemory)
    func capture(_ controller: UIViewController) {
        guard let view = controller.viewIfLoaded, view.bounds.width > 0, view.bounds.height > 0 else { return }
        let renderer = UIGraphicsImageRenderer(bounds: view.bounds)
        let image = renderer.image { context in
            // drawHierarchy captures SwiftUI and visual effects while onscreen;
            // layer rendering remains deterministic for an offscreen fallback.
            if !view.drawHierarchy(in: view.bounds, afterScreenUpdates: false) {
                view.layer.render(in: context.cgContext)
            }
            // Shared avatars are drawn by Home above NavigationStack. Their
            // invisible slots supply an exact, snapshot-only replacement.
            @MainActor func paintSlots(in candidate: UIView) {
                if let marker = candidate as? AvatarSnapshotMarker.Marker {
                    let rect = marker.convert(marker.bounds, to: view)
                    if rect.width > 0, rect.height > 0 {
                        let renderer = ImageRenderer(content: AvatarView(file: marker.file, size: rect.width))
                        renderer.scale = view.window?.screen.scale ?? UIScreen.main.scale
                        renderer.uiImage?.draw(in: rect)
                    }
                }
                for child in candidate.subviews { paintSlots(in: child) }
            }
            paintSlots(in: view)
        }
        let windowFrame: CGRect
        if let window = view.window {
            windowFrame = view.convert(view.bounds, to: window)
        } else if let navigation = controller.navigationController, let window = navigation.view.window {
            // Fallback for a controller that was already removed from its
            // container: its frame is expressed in the navigation viewport.
            windowFrame = navigation.view.convert(view.frame, to: window)
        } else { windowFrame = view.frame }
        images.setObject(Frame(image: image, windowFrame: windowFrame), forKey: controller)
    }
    func image(for controller: UIViewController) -> Frame? {
        if let cached = images.object(forKey: controller) { return cached }
        controller.loadViewIfNeeded(); controller.view.layoutIfNeeded()
        capture(controller)
        return images.object(forKey: controller)
    }
    func observe(_ navigation: UINavigationController) {
        // Retained hosting controllers are visual history, not active actions.
        // This also covers observers attached after an appearance callback.
        for controller in navigation.viewControllers {
            controller.viewIfLoaded?.accessibilityElementsHidden = controller !== navigation.topViewController
        }
        for controller in navigation.viewControllers where !controller.children.contains(where: { $0 is FrameCaptureController }) {
            let observer = FrameCaptureController()
            controller.addChild(observer)
            observer.view.frame = .zero
            observer.view.isUserInteractionEnabled = false
            controller.view.addSubview(observer.view)
            observer.didMove(toParent: controller)
            if controller.view.window != nil { capture(controller) }
        }
    }
    func navigation(in controller: UIViewController) -> UINavigationController? {
        if let navigation = controller as? UINavigationController { return navigation }
        if let navigation = controller.navigationController { return navigation }
        for child in controller.children { if let navigation = navigation(in: child) { return navigation } }
        return nil
    }
}
private final class FrameCaptureController: UIViewController {
    override func loadView() { view = UIView(); view.backgroundColor = .clear }
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        parent?.view.accessibilityElementsHidden = false
    }
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        parent?.view.accessibilityElementsHidden = false
    }
    override func viewWillDisappear(_ animated: Bool) {
        if let parent {
            NavigationFrameCache.shared.capture(parent)
            parent.view.accessibilityElementsHidden = true
        }
        super.viewWillDisappear(animated)
    }
}

/// One directional recognizer for the main area. Left drags remain available to
/// row actions; vertical scrolling and controls retain their own recognizers.
struct MainAreaPan: UIViewRepresentable {
    var enabled = true
    var allowLeft = false
    var onSafeAreaMargins: ((UIEdgeInsets) -> Void)? = nil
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
        weak var region: UIView?
        var pan: UIPanGestureRecognizer!
        init(_ owner: MainAreaPan) { self.owner = owner; super.init(); pan = UIPanGestureRecognizer(target: self, action: #selector(handle)); pan.delegate = self; pan.maximumNumberOfTouches = 1 }
        func install(_ probe: UIView) {
            guard probe.window != nil else { return }
            region = probe
            if let window = probe.window, let update = owner.onSafeAreaMargins {
                let frame = probe.convert(probe.bounds, to: window)
                let margins = UIEdgeInsets(top: min(window.safeAreaInsets.top, max(0, frame.minY - window.bounds.minY)), left: 0,
                                           bottom: min(window.safeAreaInsets.bottom, max(0, window.bounds.maxY - frame.maxY)), right: 0)
                DispatchQueue.main.async { update(margins) }
            }
            var responder: UIResponder? = probe
            while let next = responder {
                if let controller = next as? UIViewController {
                    let navigation = NavigationFrameCache.shared.navigation(in: controller)
                    navigation?.interactivePopGestureRecognizer?.isEnabled = false
                    navigation?.interactiveContentPopGestureRecognizer?.isEnabled = false
                    if let navigation { NavigationFrameCache.shared.observe(navigation) }
                    let target = controller.view!
                    if surface !== target { surface?.removeGestureRecognizer(pan); target.addGestureRecognizer(pan); surface = target }
                    return
                }
                responder = next.next
            }
        }
        func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
            guard owner.enabled, let region, region.window != nil,
                  region.bounds.contains(touch.location(in: region)) else { return false }
            func touchesPhotoPicker(_ candidate: UIView) -> Bool {
                if let marker = candidate as? AvatarSnapshotMarker.Marker,
                   marker.slot == .profile, marker.window != nil,
                   marker.bounds.contains(touch.location(in: marker)) { return true }
                return candidate.subviews.contains(where: touchesPhotoPicker)
            }
            if let surface, touchesPhotoPicker(surface) { return false }
            // The recognizer lives on the hosting view, but only this SwiftUI
            // measured surface's bounds may start it. Home measures its full page
            // so left swipes can also start in the visible sidebar.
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
            // A recognized navigation drag owns this touch until it ends.
            false
        }
        func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldBeRequiredToFailBy other: UIGestureRecognizer) -> Bool {
            // Let shouldBegin choose the axis before a scroll pan can begin.
            // Vertical drags fail navigation immediately; horizontal navigation
            // prevents scrolling for the rest of the same touch sequence.
            guard let scroll = other.view as? UIScrollView else { return false }
            return other === scroll.panGestureRecognizer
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
    func makeUIView(context: Context) -> ProbeView {
        let view = ProbeView()
        // This background only measures the card and finds its hosting view.
        // The recognizer is installed on that ancestor; a hittable transparent
        // probe can steal taps in SwiftUI button-label padding and blank space.
        view.isUserInteractionEnabled = false
        view.isAccessibilityElement = false
        view.accessibilityElementsHidden = true
        return view
    }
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
        private var capturedFrame: NavigationFrameCache.Frame?
        private var imageView: UIImageView?
        override func layoutSubviews() {
            super.layoutSubviews()
            guard let window, let capturedFrame, let imageView else { return }
            // UIKit snapshots may exclude safe areas. Preserve their original
            // point size and map their window origin into the full-card canvas.
            let origin = convert(capturedFrame.windowFrame.origin, from: window)
            imageView.frame = CGRect(origin: origin, size: capturedFrame.image.size)
        }
        override func didMoveToWindow() {
            super.didMoveToWindow()
            guard window != nil, subviews.isEmpty else { return }
            DispatchQueue.main.async { [weak self] in
                guard let self, self.subviews.isEmpty else { return }
                var responder: UIResponder? = self
                while let next = responder {
                    if let controller = next as? UIViewController, let navigation = controller.navigationController,
                       navigation.viewControllers.count > 1 {
                        let previous = navigation.viewControllers[navigation.viewControllers.count - 2]
                        guard let frame = NavigationFrameCache.shared.image(for: previous) else { return }
                        let image = UIImageView(image: frame.image)
                        image.contentMode = .topLeft
                        self.capturedFrame = frame; self.imageView = image
                        self.addSubview(image)
                        self.setNeedsLayout(); self.layoutIfNeeded()
                        return
                    }
                    responder = next.next
                }
            }
        }
    }
    func makeUIView(context: Context) -> Preview {
        let view = Preview(); view.isUserInteractionEnabled = false
        view.accessibilityElementsHidden = true
        view.backgroundColor = UIColor(DayDesign.canvas)
        return view
    }
    func updateUIView(_ view: Preview, context: Context) {}
}

/// Commit the already-rendered return directly to the path binding. DismissAction
/// can schedule a second UIKit pop transition after the custom card animation.
@MainActor
struct NavigationReturnAction {
    private let commit: () -> Bool

    @discardableResult
    func perform() -> Bool { commit() }

    init<Route: Equatable>(path: Binding<[Route]>) {
        let expectedPath = path.wrappedValue
        commit = {
            // A late or duplicate completion must never pop the next page.
            guard !expectedPath.isEmpty, path.wrappedValue == expectedPath else { return false }
            var transaction = Transaction(animation: nil)
            transaction.disablesAnimations = true
            path.transaction(transaction).wrappedValue = Array(expectedPath.dropLast())
            return true
        }
    }
    init<Item: Identifiable>(item: Binding<Item?>, expectedID: Item.ID) {
        commit = {
            guard item.wrappedValue?.id == expectedID else { return false }
            var transaction = Transaction(animation: nil)
            transaction.disablesAnimations = true
            item.transaction(transaction).wrappedValue = nil
            return true
        }
    }
}
private struct NavigationReturnKey: EnvironmentKey {
    static let defaultValue: NavigationReturnAction? = nil
}
extension EnvironmentValues {
    var navigationReturn: NavigationReturnAction? {
        get { self[NavigationReturnKey.self] }
        set { self[NavigationReturnKey.self] = newValue }
    }
}

struct SecondaryScreen<Trailing: View, Content: View>: View {
    let parent: String
    var backAttempt: (() -> Void)? = nil
    @ViewBuilder var trailing: Trailing
    @ViewBuilder var content: Content
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduced
    @Environment(\.navigationReturn) private var navigationReturn
    @State private var progress: CGFloat = 0
    @State private var tracking = false
    @State private var settling = false
    @State private var hostedMargins = UIEdgeInsets.zero
    var body: some View {
        GeometryReader { geometry in
            // NavigationStack can report zero insets after Home pads its shell.
            // Recover only the actual window safe-area gap, never keyboard space.
            let top = max(geometry.safeAreaInsets.top, hostedMargins.top)
            let bottom = max(geometry.safeAreaInsets.bottom, hostedMargins.bottom)
            let height = geometry.size.height + top + bottom
            ZStack {
                if tracking {
                    ParentScreenPreview()
                        .frame(width: geometry.size.width, height: height)
                        .offset(y: (bottom - top) / 2)
                        .accessibilityHidden(true)
                }
                VStack(spacing: 0) {
                    DayTopBar { BackControl(label: parent) { leave() } } trailing: { trailing }
                    content.frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                // The content keeps its safe-area layout; its opaque surface
                // includes both insets before clipping or moving the card.
                .frame(width: geometry.size.width, height: geometry.size.height)
                .padding(.top, top)
                .padding(.bottom, bottom)
                .background(DayDesign.canvas)
                .clipShape(RoundedRectangle(cornerRadius: 48 * progress, style: .continuous))
                .modifier(ScreenCardEdge(cornerRadius: 48 * progress, exposure: min(1, progress * 8)))
                .rotationEffect(.degrees(reduced ? 0 : 2.5 * progress))
                .offset(x: geometry.size.width * progress, y: (bottom - top) / 2 + (reduced ? 0 : 20 * progress))
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
            .background(DayDesign.canvas.ignoresSafeArea())
            .background(MainAreaPan(enabled: !settling, onSafeAreaMargins: { margins in
                if hostedMargins != margins { hostedMargins = margins }
            }, changed: { x in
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
                        else { commitReturn() }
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
        } completion: { commitReturn() }
    }
    private func commitReturn() {
        if let navigationReturn {
            if !navigationReturn.perform() {
                var transaction = Transaction(animation: nil)
                transaction.disablesAnimations = true
                withTransaction(transaction) {
                    progress = 0
                    tracking = false
                    settling = false
                }
            }
        } else {
            var transaction = Transaction(animation: nil)
            transaction.disablesAnimations = true
            withTransaction(transaction) { dismiss() }
        }
    }
}

// A single avatar is painted above the screen surfaces. Slots supply geometry,
// keeping photos pickers and buttons at their real destinations and hittable.
enum AvatarSlot: Hashable { case sidebar, profile, toolbar }
struct AvatarAnchors: PreferenceKey {
    static var defaultValue: [AvatarSlot: Anchor<CGRect>] { [:] }
    static func reduce(value: inout [AvatarSlot: Anchor<CGRect>], nextValue: () -> [AvatarSlot: Anchor<CGRect>]) { value.merge(nextValue(), uniquingKeysWith: { _, new in new }) }
}
private struct AvatarSnapshotMarker: UIViewRepresentable {
    var file: URL?
    var slot: AvatarSlot
    final class Marker: UIView { var file: URL?; var slot: AvatarSlot = .toolbar }
    func makeUIView(context: Context) -> Marker { let view = Marker(); view.isUserInteractionEnabled = false; return view }
    func updateUIView(_ view: Marker, context: Context) { view.file = file; view.slot = slot }
}
struct SharedAvatarSlot: View {
    let slot: AvatarSlot
    let size: CGFloat
    var file: URL? = nil
    var body: some View {
        Color.clear.frame(width: size, height: size).contentShape(Circle())
            .background(AvatarSnapshotMarker(file: file, slot: slot))
            .anchorPreference(key: AvatarAnchors.self, value: .bounds) { [slot: $0] }
    }
}

/// Draft ownership is transient and separate from persisted app data.
struct UnsavedDraftProtection: ViewModifier {
    let store: DayStore
    let hasChanges: Bool
    var dismissBeforeNavigation = false
    @Environment(\.dismiss) private var dismiss
    @State private var owner = UUID()
    @State private var active = false
    @State private var confirmingNavigation = false
    func body(content: Content) -> some View {
        content
            .onAppear {
                active = true
                store.openEditors.insert(owner)
                if hasChanges { store.unsavedEditors.insert(owner) }
            }
            .onChange(of: hasChanges, initial: true) { _, dirty in
                if dirty && active { store.unsavedEditors.insert(owner) }
                else { store.unsavedEditors.remove(owner) }
            }
            .onChange(of: store.pendingWidgetURL) { _, url in
                if active && hasChanges && url != nil { confirmingNavigation = true }
            }
            .onDisappear {
                active = false
                store.unsavedEditors.remove(owner)
                store.openEditors.remove(owner)
                store.cloud.localEdit(store)
            }
            .onChange(of: confirmingNavigation) { _, showing in
                if !showing { store.pendingWidgetURL = nil }
            }
            .alert(l("放弃未保存的修改并打开小组件？", "Discard changes and open the widget?"), isPresented: $confirmingNavigation) {
                Button(l("放弃修改", "Discard changes"), role: .destructive) {
                    guard let url = store.pendingWidgetURL else { return }
                    store.pendingWidgetURL = nil
                    store.unsavedEditors.remove(owner)
                    if dismissBeforeNavigation { dismiss() }
                    DispatchQueue.main.async { store.approvedWidgetURL = url }
                }
                Button(l("继续编辑", "Keep editing"), role: .cancel) { store.pendingWidgetURL = nil }
            }
    }
}
