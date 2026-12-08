import SwiftUI
import DaymarkCore

indirect enum DayRoute: Hashable {
    case add, edit(UUID), countdownEditor(UUID), detail(UUID), organize, editChapter(UUID, UUID), chapter(UUID, UUID), archive(UUID), widgets, backup
    static func opening(_ day: DayRecord) -> DayRoute {
        day.kind == .countdown ? .countdownEditor(day.id) : .detail(day.id)
    }
}
enum PrimaryPage: String, CaseIterable { case home, widgets, profile, login, language, about
    var title: String { switch self { case .home: "Daymark"; case .widgets: "Widgets"; case .profile: "Profile"; case .login: "Login"; case .language: "Language"; case .about: "About" } }
    var icon: String { switch self { case .home: "calendar"; case .widgets: "square.grid.2x2"; case .profile: "person"; case .login: "person"; case .language: "globe"; case .about: "info.circle" } }
}
struct HomeView: View {
    @Bindable var store: DayStore
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduced
    @AppStorage("daymark.guestEntered") private var guestEntered = false
    @State private var path: [DayRoute] = []
    @State private var page = PrimaryPage.home
    @State private var drawer: CGFloat = 0
    @State private var sidebarPresented = false
    @State private var dragOrigin: CGFloat?
    @State private var selectedPage = PrimaryPage.home
    @State private var drawerTransition = 0
    @State private var cardExit: CGFloat = 0
    @State private var switchingPage = false
    @State private var deferredURL: URL?
    private var animation: Animation { reduced ? .easeOut(duration: 0.15) : DayDesign.motion }
    var body: some View {
        GeometryReader { geometry in
            let top = geometry.safeAreaInsets.top
            let bottom = geometry.safeAreaInsets.bottom
            let screenHeight = geometry.size.height + top + bottom
            let travel = geometry.size.width * 0.72 - 6
            let cardScale = 1 - 0.05 * drawer
            let cardTilt = reduced ? 0 : 2.7 * drawer
            let radians = cardTilt * .pi / 180
            // Refined pose: 95% scale, 2.7 degrees, 72% horizontal travel minus 6pt.
            // Adapt its status-bar clearance to the native safe area. Scaling
            // already lowers the top edge, so subtract that inset to keep its
            // current vertical position fixed rather than
            // adding a second gap above the card. Raise the resting card 16pt
            // to reveal its lower corner, matching the approved HTML crop.
            let rotationLift = geometry.size.width / 2 * sin(radians)
                - screenHeight / 2 * (1 - cos(radians))
            let scaleInset = screenHeight * (1 - cardScale) / 2
            let cardDrop = (top - 14) * drawer + rotationLift * cardScale - scaleInset
            // Stop as soon as the rotated card and its shadow clear the viewport.
            // The former 1.2-screen travel spent most of the transition offscreen.
            let exitTravel = max(0, geometry.size.width - travel * drawer
                + (geometry.size.width * cos(radians) + screenHeight * sin(radians)
                   - geometry.size.width) / 2 + 32)
            ZStack(alignment: .leading) {
                DayDesign.canvas.ignoresSafeArea()
                Group {
                    // Opacity alone leaves SwiftUI's buttons in the accessibility
                    // tree. Keep the layout anchors while genuinely hiding the
                    // closed panel, after its closing animation has finished.
                    if sidebarPresented { sidebar }
                    else { sidebar.hidden() }
                }.frame(width: geometry.size.width * 0.74, height: geometry.size.height)
                    .offset(x: -24 * (1 - drawer)).opacity(Double(drawer))
                    .accessibilityElement(children: .contain)
                    .accessibilityHidden(drawer < 0.5)
                    .allowsHitTesting(drawer > 0.05)
                NavigationStack(path: $path) {
                    VStack(spacing: 0) {
                        DayTopBar {
                            Button { setDrawer(drawer > 0.5 ? 0 : 1) } label: {
                                Group {
                                if page == .home { BrandLockup(fontSize: 24) }
                                else if page == .profile { Image(systemName: "line.3.horizontal") }
                                else {
                                    SharedAvatarSlot(slot: .toolbar, size: 36, file: store.imageURL(store.snapshot.preferences.avatar))
                                        .frame(width: 44, height: 44)
                                }
                                }.frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
                            }.buttonStyle(.plain).disabled(switchingPage)
                                .accessibilityLabel(l("打开侧栏", "Open sidebar")).accessibilityIdentifier("open-sidebar")
                        } trailing: {
                            if page == .home { Button(l("整理", "Organize")) { path.append(.organize) }.accessibilityIdentifier("organize") }
                        }
                        Group {
                            switch page {
                            case .home: DaysListView(store: store, path: $path)
                            case .profile: ProfileView(store: store, path: $path, sharesAvatar: true, openLogin: { selectPage(.login) })
                            case .widgets: SharingStatusView(store: store)
                            case .login: LoginView(store: store) { guestEntered = true; selectPage(.profile) }
                            case .language: LanguageView(store: store)
                            case .about: AboutView(store: store, path: $path)
                            }
                        }
                    }
                    .background(DayDesign.canvas).toolbar(.hidden, for: .navigationBar)
                    .navigationDestination(for: DayRoute.self) { route in
                        destination(route).toolbar(.hidden, for: .navigationBar)
                            .environment(\.navigationReturn, NavigationReturnAction(path: $path))
                    }
                }
                // Keep the content at its original layout size, then transform the
                // complete screen surface (including safe-area background) as one card.
                .ignoresSafeArea(.container)
                .padding(.top, top)
                .padding(.bottom, bottom)
                .frame(width: geometry.size.width, height: screenHeight)
                .background(DayDesign.canvas)
                .clipShape(RoundedRectangle(cornerRadius: drawer > 0 ? 48 : 0, style: .continuous))
                .modifier(ScreenCardEdge(cornerRadius: drawer > 0 ? 48 : 0, exposure: drawer))
                .scaleEffect(cardScale, anchor: .center)
                .rotation3DEffect(.degrees(reduced ? 0 : -2 * drawer), axis: (x: 0, y: 1, z: 0), anchor: .leading, perspective: 0.25)
                .rotationEffect(.degrees(cardTilt), anchor: .center)
                .offset(x: travel * drawer + exitTravel * cardExit, y: (bottom - top) / 2 + cardDrop + exitTravel * tan(radians) * cardExit)
                .overlay {
                    if drawer > 0.99 {
                        Color.clear.contentShape(Rectangle()).onTapGesture { setDrawer(0) }
                            .offset(x: travel).accessibilityLabel(l("收起侧栏", "Close sidebar"))
                    }
                }

            }.frame(width: geometry.size.width, height: geometry.size.height)
                .background(MainAreaPan(enabled: path.isEmpty && !switchingPage, allowLeft: drawer > 0.5, changed: { translation in
                    if dragOrigin == nil {
                        drawerTransition += 1
                        dragOrigin = drawer
                        sidebarPresented = true
                    }
                    drawer = min(1, max(0, (dragOrigin ?? 0) + translation / travel))
                }, ended: { translation, velocity, cancelled in
                    guard let origin = dragOrigin else { return }
                    let predicted = drawer + velocity * 0.18 / travel
                    dragOrigin = nil
                    let target: CGFloat = cancelled ? origin : (predicted > 0.5 ? 1 : 0)
                    setDrawer(target, playsSnap: !cancelled && (origin > 0.5) != (target > 0.5))
                }))
        }
        .overlayPreferenceValue(AvatarAnchors.self) { anchors in
            GeometryReader { geometry in
                if let sideAnchor = anchors[.sidebar] {
                    let side = geometry[sideAnchor]
                    let main = (anchors[page == .profile ? .profile : .toolbar]).map { geometry[$0] } ?? side
                    let fraction = drawer
                    let size = main.width + (side.width - main.width) * fraction
                    AvatarView(file: store.imageURL(store.snapshot.preferences.avatar), size: size)
                        .overlay(alignment: .bottomTrailing) {
                            if page == .profile {
                                Image(systemName: "camera.fill").font(.system(size: 10)).padding(6)
                                    .background(DayDesign.paper, in: Circle()).foregroundStyle(DayDesign.accent)
                                    .opacity(Double(1 - drawer))
                            }
                        }
                        .position(x: main.midX + (side.midX - main.midX) * fraction,
                                  y: main.midY + (side.midY - main.midY) * fraction)
                        .opacity(path.isEmpty ? (page == .home ? Double(drawer) : 1) : 0)
                        .allowsHitTesting(false).accessibilityHidden(true)
                }
            }
        }
        .overlay(alignment: .top) {
            if let message = store.message {
                Text(message).dayText(.secondary).padding(.horizontal, 20).padding(.vertical, 14)
                    .background(.regularMaterial, in: Capsule()).shadow(color: .black.opacity(0.08), radius: 8, y: 4)
                    .padding(.horizontal, 24).padding(.top, 8).onTapGesture { store.message = nil }
                    .task(id: message) { try? await Task.sleep(for: .seconds(3)); if store.message == message { store.message = nil } }
                    .transition(.move(edge: .top).combined(with: .opacity)).accessibilityIdentifier("status-message")
            }
        }.animation(.easeOut(duration: 0.2), value: store.message)
        .onChange(of: scenePhase, initial: true) { _, phase in
            if phase == .active { store.reload() }
            store.cloud.setActive(phase == .active, store: store)
        }
        .onOpenURL { requestNavigation($0) }
        .onChange(of: switchingPage) { _, switching in
            if !switching, let url = deferredURL { deferredURL = nil; requestNavigation(url) }
        }
        .onChange(of: store.approvedWidgetURL) { _, url in
            if let url { store.approvedWidgetURL = nil; requestNavigation(url) }
        }
    }
    private func requestNavigation(_ url: URL) {
        guard url.scheme == "daymark", url.host == "widgets" || url.host == "day" else { return }
        if switchingPage { deferredURL = url; return }
        if !store.unsavedEditors.isEmpty { store.pendingWidgetURL = url }
        else { navigate(to: url) }
    }
    private func navigate(to url: URL) {
        store.reload(); setDrawer(0)
        if url.host == "day", let id = UUID(uuidString: url.lastPathComponent),
           let day = store.snapshot.events.first(where: { $0.id == id }) {
            page = .home; selectedPage = .home; path = [.opening(day)]
        } else {
            page = .widgets; selectedPage = .widgets; path = []
        }
    }

    private func setDrawer(_ value: CGFloat, playsSnap: Bool = false) {
        drawerTransition += 1
        let transition = drawerTransition
        if value > 0 { sidebarPresented = true }
        withAnimation(animation, completionCriteria: .removed) { drawer = value } completion: {
            // A new gesture or navigation can supersede an unfinished settle.
            guard drawerTransition == transition, dragOrigin == nil, drawer == value else { return }
            if drawer == 0 { sidebarPresented = false }
            if playsSnap { DayHaptics.play(.snap) }
        }
    }
    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 20) {
            Button { selectPage((guestEntered || store.cloud.account != nil) ? .profile : .login) } label: {
                VStack(alignment: .leading, spacing: 10) {
                    SharedAvatarSlot(slot: .sidebar, size: 58, file: store.imageURL(store.snapshot.preferences.avatar))
                    Text(store.snapshot.preferences.name).font(.system(size: 17)).foregroundStyle(.primary).lineLimit(2)
                    Text(l("未登录 · 游客", "Guest · Not signed in")).dayText(.caption).foregroundStyle(.secondary)
                }.padding(.leading, 16).frame(maxWidth: .infinity, alignment: .leading).contentShape(Rectangle())
            }.buttonStyle(.plain).accessibilityIdentifier("sidebar-profile")
            VStack(spacing: 4) {
                ForEach([PrimaryPage.home, .widgets, .language, .about], id: \.self) { item in
                    Button {
                        selectPage(item)
                    } label: {
                        HStack(spacing: 14) {
                            Image(systemName: item.icon).font(.system(size: 18, weight: .regular)).frame(width: 24).accessibilityHidden(true)
                            Text(item.title).dayText(.navigation)
                            Spacer(minLength: 0)
                        }.padding(.vertical, 13).padding(.horizontal, 16).frame(minHeight: 48)
                            .foregroundStyle(selectedPage == item ? DayDesign.accent : DayDesign.ink)
                            .background(selectedPage == item ? DayDesign.selected : .clear, in: RoundedRectangle(cornerRadius: 12))
                            .contentShape(Rectangle())
                    }.buttonStyle(.plain).accessibilityIdentifier("sidebar-" + item.rawValue)
                }
            }
            Spacer(minLength: 0)
        }.padding(.horizontal, DayDesign.spacing).padding(.top, 44)
    }
    private func selectPage(_ next: PrimaryPage) {
        guard next != selectedPage else { return }
        selectedPage = next
        guard !switchingPage, next != page else { return }
        switchCard()
    }
    private func switchCard() {
        switchingPage = true
        withAnimation(reduced ? .easeOut(duration: 0.12) : .easeIn(duration: 0.14), completionCriteria: .logicallyComplete) {
            cardExit = 1
        } completion: {
            // Commit the latest intent only when the entire old card is offscreen.
            var transaction = Transaction(); transaction.disablesAnimations = true
            if page != selectedPage {
                withTransaction(transaction) { page = selectedPage; path.removeAll() }
            }
            withAnimation(reduced ? .easeOut(duration: 0.12) : .easeOut(duration: 0.18), completionCriteria: .logicallyComplete) {
                cardExit = 0
            } completion: {
                switchingPage = false
                if page != selectedPage { switchCard() }
            }
        }
    }
    @ViewBuilder private func destination(_ route: DayRoute) -> some View {
        switch route {
        case .add: DayEditorView(store: store, existing: nil)
        case .edit(let id): if let event = store.snapshot.events.first(where: { $0.id == id }) { DayEditorView(store: store, existing: event) }
        case .archive(let id): if let event = store.snapshot.events.first(where: { $0.id == id }) { DayEditorView(store: store, existing: event, archive: true) }
        case .countdownEditor(let id): if let event = store.snapshot.events.first(where: { $0.id == id }) { DayEditorView(store: store, existing: event, parent: "Daymark") }
        case .detail(let id): DayDetailView(store: store, id: id, path: $path)
        case .organize: OrganizeView(store: store)
        case .chapter(let id, let child): ChapterEditorView(store: store, parentID: id, chapterID: child, onDeleted: { if !path.isEmpty { path.removeLast() } })
        case .editChapter(let id, let child): ChapterEditorView(store: store, parentID: id, chapterID: child, onDeleted: { if !path.isEmpty { path.removeLast() } })
        case .widgets: SharingStatusView(store: store)
        case .backup: BackupView(store: store, openLogin: { selectPage(.login) })
        }
    }
}
struct DaysListView: View {
    @Bindable var store: DayStore
    @Binding var path: [DayRoute]
    @State private var deleting: DayRecord?
    @State private var filter = DayListFilter.all
    private var visibleDays: [DayRecord] { store.snapshot.orderedEvents.filter(filter.includes) }
    var body: some View {
        List {
            if let issue = store.storageIssue { Text(issue).font(.footnote).foregroundStyle(.red).listRowBackground(Color.clear) }
            if !store.snapshot.events.isEmpty {
                if let focus = visibleDays.first {
                    TimelineView(.periodic(from: .daymarkMinute, by: 60)) { context in
                        DayFocusCard(day: focus, now: context.date) { path.append(.opening(focus)) }
                    }
                    .listRowInsets(EdgeInsets(top: 0, leading: 0, bottom: 20, trailing: 0))
                    .listRowBackground(Color.clear).listRowSeparator(.hidden)
                }
                DayFilterBar(selection: $filter, days: store.snapshot.events)
                    .overlay(alignment: .top) { Hairline() }
                    .listRowInsets(EdgeInsets(top: 0, leading: 0, bottom: 0, trailing: 0))
                    .listRowBackground(Color.clear).listRowSeparator(.hidden)
            }
            if visibleDays.isEmpty && !store.snapshot.events.isEmpty {
                DayEmptyState(title: l("还没有这类日子", "No days here yet"), message: l("点击右下角，记下一个新的日子。", "Tap + to add a new day."))
                    .listRowBackground(Color.clear).listRowSeparator(.hidden)
            }
            ForEach(visibleDays) { event in
                Button { path.append(.opening(event)) } label: {
                    TimelineView(.periodic(from: .daymarkMinute, by: 60)) { context in
                        DaySummaryRow(event: event, now: context.date)
                    }
                }.buttonStyle(.plain).accessibilityIdentifier("day-" + event.name)
                    .listRowInsets(EdgeInsets(top: 0, leading: 0, bottom: 0, trailing: 0))
                    .listRowSeparatorTint(DayDesign.separator)
                    .listRowBackground(event.pinned ? DayDesign.pinned : DayDesign.canvas)
                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                        Button(role: .destructive) { deleting = event } label: { Label(l("删除", "Delete"), systemImage: "trash") }
                        Button { store.perform { try store.togglePin(event) } } label: { Label(event.pinned ? l("取消置顶", "Unpin") : l("置顶", "Pin"), systemImage: event.pinned ? "pin.slash" : "pin") }.tint(DayDesign.accent)
                    }
            }
        }
        .listStyle(.plain).contentMargins(.horizontal, DayDesign.spacing, for: .scrollContent)
        .contentMargins(.top, 8).scrollContentBackground(.hidden)
        .onChange(of: store.snapshot.events.count) { previous, current in
            if current > previous { filter = .all }
        }
        .overlay { if store.snapshot.events.isEmpty && store.storageIssue == nil { DayEmptyState().allowsHitTesting(false) } }
        .safeAreaInset(edge: .bottom, alignment: .trailing) {
            Button {
                guard path.isEmpty, store.canSave else { return }
                path.append(.add)
            } label: {
                Image(systemName: "plus").font(.system(size: 24)).foregroundStyle(DayDesign.onInk).frame(width: 56, height: 56)
                    .background(DayDesign.ink, in: Circle()).shadow(color: .black.opacity(0.10), radius: 8, x: 0, y: 4)
                    .shadow(color: .black.opacity(0.04), radius: 2, x: 0, y: 1)
            }.buttonStyle(.plain).disabled(!store.canSave).accessibilityIdentifier("add-day").accessibilityLabel(l("添加日子", "Add day"))
                .padding(.trailing, 24).padding(.bottom, 18)
        }
        .alert(l("删除日子及其全部子日历？", "Delete this day and all its chapters?"), isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } })) {
            Button(l("删除", "Delete"), role: .destructive) { if let event = deleting { store.perform(feedback: .success) { try store.delete(event.id) } }; deleting = nil }
            Button(l("取消", "Cancel"), role: .cancel) { deleting = nil }
        }
    }
}
struct DaySummaryRow: View {
    let event: DayRecord
    let now: Date
    var body: some View {
        HStack(spacing: 12) {
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                Text(event.name).dayText(.body).foregroundStyle(DayDesign.ink)
                    .lineLimit(1).truncationMode(.tail)
                    .frame(maxWidth: .infinity, alignment: .leading)
                CountLabel(event: event, now: now).fixedSize().layoutPriority(1)
            }
            RowChevron()
        }.padding(.vertical, 16).frame(minHeight: DayDesign.rowHeight).contentShape(Rectangle())
    }
}
struct CountLabel: View {
    @ScaledMetric(relativeTo: .title3) private var numberSize: CGFloat = 20
    let event: DayRecord
    var now = Date()
    var body: some View {
        if let value = try? DayCounter.value(for: event, now: now) {
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                if value.state == .today { Text(l("就是今天", "Today")).font(.system(size: numberSize, weight: .bold)) }
                else {
                    Text(value.state == .record ? l("已经", "Since") : value.state == .past ? l("过去", "Past") : l("还有", "Until")).dayText(.caption)
                    Text(value.days).font(.system(size: numberSize, weight: .regular, design: .rounded)).monospacedDigit()
                    Text(l("天", "d")).dayText(.caption)
                }
            }.foregroundStyle(DayDesign.listCount).lineLimit(1).minimumScaleFactor(0.7)
        }
    }
}
