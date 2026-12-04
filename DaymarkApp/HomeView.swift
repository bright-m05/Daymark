import SwiftUI
import DaymarkCore

indirect enum DayRoute: Hashable {
    case add, edit(UUID), detail(UUID), organize, editChapter(UUID, UUID), chapter(UUID, UUID), archive(UUID), widgets, backup
}
enum PrimaryPage: String, CaseIterable { case home, profile, language, about
    var title: String { switch self { case .home: "Daymark"; case .profile: l("个人信息", "Profile"); case .language: l("语言", "Language"); case .about: l("关于", "About") } }
    var icon: String { switch self { case .home: "calendar"; case .profile: "person"; case .language: "globe"; case .about: "info.circle" } }
}
struct HomeView: View {
    @Bindable var store: DayStore
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduced
    @State private var path: [DayRoute] = []
    @State private var page = PrimaryPage.home
    @State private var drawer: CGFloat = 0
    @State private var dragOrigin: CGFloat?
    @Namespace private var avatarSpace
    private var animation: Animation { reduced ? .easeOut(duration: 0.15) : DayDesign.motion }
    var body: some View {
        GeometryReader { geometry in
            let top = geometry.safeAreaInsets.top
            let bottom = geometry.safeAreaInsets.bottom
            let screenHeight = geometry.size.height + top + bottom
            let travel = geometry.size.width * 0.86
            ZStack(alignment: .leading) {
                DayDesign.canvas.ignoresSafeArea()
                sidebar.frame(width: geometry.size.width * 0.80, height: geometry.size.height).offset(x: -24 * (1 - drawer)).opacity(Double(drawer))
                    .accessibilityHidden(drawer < 0.5)
                NavigationStack(path: $path) {
                    VStack(spacing: 0) {
                        DayTopBar {
                            Button { setDrawer(drawer > 0.5 ? 0 : 1) } label: {
                                Group {
                                if page == .home { BrandLockup(fontSize: 24) }
                                else if page == .profile { Image(systemName: "line.3.horizontal") }
                                else {
                                    AvatarView(file: store.imageURL(store.snapshot.preferences.avatar), size: 36)
                                        .matchedGeometryEffect(id: "avatar", in: avatarSpace, isSource: drawer < 0.5)
                                        .opacity(drawer > 0.5 ? 0 : 1).frame(width: 44, height: 44)
                                }
                                }.frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
                            }.buttonStyle(.plain).accessibilityLabel(l("打开侧栏", "Open sidebar")).accessibilityIdentifier("open-sidebar")
                        } trailing: {
                            if page == .home { Button(l("整理", "Organize")) { path.append(.organize) }.accessibilityIdentifier("organize") }
                        }
                        Group {
                            switch page {
                            case .home: DaysListView(store: store, path: $path)
                            case .profile: ProfileView(store: store)
                            case .language: LanguageView(store: store)
                            case .about: AboutView(store: store, path: $path)
                            }
                        }.id(page).transition(.asymmetric(insertion: .offset(x: 35, y: 12).combined(with: .opacity), removal: .offset(x: 50, y: 18).combined(with: .opacity)))
                    }
                    .background(DayDesign.canvas).toolbar(.hidden, for: .navigationBar)
                    .navigationDestination(for: DayRoute.self) { route in destination(route).toolbar(.hidden, for: .navigationBar) }
                }
                // Keep the content at its original layout size, then transform the
                // complete screen surface (including safe-area background) as one card.
                .ignoresSafeArea(.container)
                .padding(.top, top)
                .padding(.bottom, bottom)
                .frame(width: geometry.size.width, height: screenHeight)
                .background(DayDesign.canvas)
                .clipShape(RoundedRectangle(cornerRadius: drawer > 0 ? 48 : 0, style: .continuous))
                .shadow(color: .black.opacity(drawer == 0 ? 0 : 0.12), radius: 14, x: -3, y: 5)
                .rotation3DEffect(.degrees(reduced ? 0 : -2 * drawer), axis: (x: 0, y: 1, z: 0), anchor: .leading, perspective: 0.25)
                .rotationEffect(.degrees(reduced ? 0 : 2.5 * drawer), anchor: .center)
                .scaleEffect(1 - 0.04 * drawer, anchor: .center)
                .offset(x: travel * drawer, y: (bottom - top) / 2 + 20 * drawer)
                .overlay {
                    if drawer > 0.99 {
                        Color.clear.contentShape(Rectangle()).onTapGesture { setDrawer(0) }
                            .offset(x: travel).accessibilityLabel(l("收起侧栏", "Close sidebar"))
                    }
                }
                .simultaneousGesture(DragGesture(minimumDistance: 12).onChanged { value in
                    guard path.isEmpty, abs(value.translation.width) > abs(value.translation.height), value.startLocation.x < 24 || drawer > 0 else { return }
                    if dragOrigin == nil { dragOrigin = drawer }
                    drawer = min(1, max(0, (dragOrigin ?? 0) + value.translation.width / travel))
                }.onEnded { value in
                    guard let origin = dragOrigin else { return }
                    let predicted = origin + value.predictedEndTranslation.width / travel
                    dragOrigin = nil; setDrawer(predicted > 0.5 ? 1 : 0)
                })
            }.frame(width: geometry.size.width, height: geometry.size.height)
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
        .onChange(of: scenePhase) { _, phase in if phase == .active { store.reload() } }
        .onOpenURL { url in
            guard url.scheme == "daymark", url.host == "day", let id = UUID(uuidString: url.lastPathComponent) else { return }
            store.reload(); setDrawer(0); page = .home
            if store.snapshot.events.contains(where: { $0.id == id }) { path = [.detail(id)] }
        }
    }
    private func setDrawer(_ value: CGFloat) { withAnimation(animation) { drawer = value } }
    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 20) {
            Button { withAnimation(animation) { page = .profile } } label: {
                VStack(alignment: .leading, spacing: 10) {
                    AvatarView(file: store.imageURL(store.snapshot.preferences.avatar), size: 58)
                        .matchedGeometryEffect(id: "avatar", in: avatarSpace, isSource: drawer >= 0.5).opacity(drawer < 0.5 ? 0 : 1)
                    Text(store.snapshot.preferences.name).font(.system(size: 17)).foregroundStyle(.primary).lineLimit(2)
                    Text(l("本机资料", "Local profile")).dayText(.caption).foregroundStyle(.secondary)
                }.frame(maxWidth: .infinity, alignment: .leading).contentShape(Rectangle())
            }.buttonStyle(.plain).accessibilityIdentifier("sidebar-profile")
            VStack(spacing: 4) {
                ForEach(PrimaryPage.allCases, id: \.self) { item in
                    Button {
                        withAnimation(animation) { page = item }
                    } label: {
                        HStack(spacing: 14) {
                            Image(systemName: item.icon).font(.system(size: 18, weight: .regular)).frame(width: 24).accessibilityHidden(true)
                            Text(item.title).dayText(.navigation)
                            Spacer(minLength: 0)
                        }.padding(.vertical, 13).padding(.horizontal, 16).frame(minHeight: 48)
                            .foregroundStyle(page == item ? DayDesign.accent : DayDesign.ink)
                            .background(page == item ? DayDesign.selected : .clear, in: RoundedRectangle(cornerRadius: 12))
                            .contentShape(Rectangle())
                    }.buttonStyle(.plain).accessibilityIdentifier("sidebar-" + item.rawValue)
                }
            }
            Spacer()
        }.padding(.horizontal, DayDesign.spacing).padding(.top, 28)
    }
    @ViewBuilder private func destination(_ route: DayRoute) -> some View {
        switch route {
        case .add: DayEditorView(store: store, existing: nil)
        case .edit(let id): if let event = store.snapshot.events.first(where: { $0.id == id }) { DayEditorView(store: store, existing: event) }
        case .archive(let id): if let event = store.snapshot.events.first(where: { $0.id == id }) { DayEditorView(store: store, existing: event, archive: true) }
        case .detail(let id): DayDetailView(store: store, id: id, path: $path)
        case .organize: OrganizeView(store: store)
        case .chapter(let id, let child): ChapterDetailView(store: store, parentID: id, chapterID: child, path: $path)
        case .editChapter(let id, let child): ChapterEditorView(store: store, parentID: id, chapterID: child, onDeleted: { path.removeLast(min(2, path.count)) })
        case .widgets: SharingStatusView(store: store)
        case .backup: BackupView(store: store)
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
                Section {
                    if let focus = visibleDays.first {
                        TimelineView(.periodic(from: .daymarkMinute, by: 60)) { context in
                            DayFocusCard(day: focus, now: context.date) { path.append(.detail(focus.id)) }
                        }
                    }
                    DayFilterBar(selection: $filter, days: store.snapshot.events)
                }.listRowInsets(EdgeInsets(top: 0, leading: 0, bottom: 12, trailing: 0))
                    .listRowBackground(Color.clear).listRowSeparator(.hidden)
            }
            if visibleDays.isEmpty && !store.snapshot.events.isEmpty {
                DayEmptyState(title: l("还没有这类日子", "No days here yet"), message: l("点击右下角，记下一个新的日子。", "Tap + to add a new day."))
                    .listRowBackground(Color.clear).listRowSeparator(.hidden)
            }
            Section {
            ForEach(visibleDays) { event in
                Button { path.append(.detail(event.id)) } label: {
                    TimelineView(.periodic(from: .daymarkMinute, by: 60)) { context in
                        DaySummaryRow(event: event, now: context.date)
                    }
                }.buttonStyle(.plain).accessibilityIdentifier("day-" + event.name)
                    .listRowInsets(EdgeInsets(top: 0, leading: 0, bottom: 0, trailing: 0))
                    .listRowSeparatorTint(DayDesign.separator)
                    .listRowBackground(event.pinned ? DayDesign.pinned : DayDesign.canvas)
                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                        Button(role: .destructive) { deleting = event } label: { Label(l("删除", "Delete"), systemImage: "trash") }
                        Button { store.perform(feedback: .selection) { try store.togglePin(event) } } label: { Label(event.pinned ? l("取消置顶", "Unpin") : l("置顶", "Pin"), systemImage: event.pinned ? "pin.slash" : "pin") }.tint(DayDesign.accent)
                    }
            }
            }
        }
        .listStyle(.plain).listSectionSpacing(12).contentMargins(.horizontal, DayDesign.spacing, for: .scrollContent)
        .contentMargins(.top, 8).scrollContentBackground(.hidden)
        .onChange(of: store.snapshot.events.count) { previous, current in
            if current > previous { filter = .all }
        }
        .overlay { if store.snapshot.events.isEmpty && store.storageIssue == nil { DayEmptyState().allowsHitTesting(false) } }
        .safeAreaInset(edge: .bottom, alignment: .trailing) {
            Button { path.append(.add) } label: {
                Image(systemName: "plus").font(.system(size: 24)).foregroundStyle(DayDesign.onInk).frame(width: 48, height: 48)
                    .background(DayDesign.ink, in: Circle()).shadow(color: .black.opacity(0.10), radius: 8, x: 0, y: 4)
                    .shadow(color: .black.opacity(0.04), radius: 2, x: 0, y: 1)
            }.buttonStyle(.plain).disabled(!store.canSave).accessibilityIdentifier("add-day").accessibilityLabel(l("添加日子", "Add day"))
                .padding(.trailing, 24).padding(.bottom, 18)
        }
        .confirmationDialog(l("删除日子及其全部子日历？", "Delete this day and all its chapters?"), isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } }), titleVisibility: .visible) {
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
                Text(event.name).dayText(.body).foregroundStyle(.primary)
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
                if value.state == .today { Text(l("就是今天", "Today")).font(.system(size: numberSize)) }
                else {
                    Text(value.state == .record ? l("已经", "Since") : value.state == .past ? l("过去", "Past") : l("还有", "Until")).dayText(.caption)
                    Text(value.days).font(.system(size: numberSize, weight: .regular, design: .rounded)).monospacedDigit()
                    Text(l("天", "d")).dayText(.caption)
                }
            }.foregroundStyle(DayDesign.color(value.state)).lineLimit(1).minimumScaleFactor(0.7)
        }
    }
}
