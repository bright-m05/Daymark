import SwiftUI
import DaymarkCore

struct HomeView: View {
    @Bindable var store: DayStore
    @Environment(\.scenePhase) private var scenePhase
    @State private var path: [UUID] = []
    @State private var adding = false
    @State private var diagnostics = false
    var body: some View {
        NavigationStack(path: $path) {
            List {
                if let issue = store.storageIssue {
                    Section {
                        Label(issue, systemImage: "exclamationmark.circle").foregroundStyle(.secondary)
                        Button("检查小组件连接") { diagnostics = true }
                    }
                }
                if store.snapshot.events.isEmpty {
                    ContentUnavailableView("从一个日子开始", systemImage: "calendar", description: Text("记录已经走过的时光，或期待下一次相遇。"))
                        .listRowBackground(Color.clear)
                }
                ForEach(store.snapshot.events) { event in
                    NavigationLink(value: event.id) {
                        HStack(spacing: 12) {
                            Text(event.name).font(.body).lineLimit(2)
                            Spacer(minLength: 8)
                            TimelineView(.periodic(from: .now, by: 60)) { context in
                                if let count = try? DayCounter.value(for: event, now: context.date) {
                                    if count.state == .today { Text("就是今天").font(.system(size: 20)) }
                                    else { Text(count.days + " 天").monospacedDigit() }
                                }
                            }.foregroundStyle(.secondary)
                        }.padding(.vertical, 10)
                    }
                }
                Section {
                    Text("Days since. Days until.").font(.caption).frame(maxWidth: .infinity).foregroundStyle(.tertiary)
                }.listRowBackground(Color.clear)
            }
            .navigationTitle("Daymark").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { diagnostics = true } label: { Image(systemName: "square.grid.2x2") }.accessibilityLabel("小组件连接")
                }
            }
            .safeAreaInset(edge: .bottom, alignment: .trailing) {
                Button { adding = true } label: {
                    Image(systemName: "plus").font(.system(size: 24, weight: .regular))
                        .foregroundStyle(.white).frame(width: 58, height: 58)
                        .background(.tint, in: Circle())
                        .shadow(color: .black.opacity(0.14), radius: 9, x: 0, y: 4)
                }.accessibilityLabel("添加日子").disabled(!store.canSave).padding(.trailing, 22).padding(.bottom, 12)
            }
            .navigationDestination(for: UUID.self) { id in DayDetailView(store: store, id: id) }
            .sheet(isPresented: $adding) { DayEditorView(store: store, existing: nil) }
            .sheet(isPresented: $diagnostics) { SharingStatusView(store: store) }
            .onChange(of: scenePhase) { _, phase in if phase == .active { store.reload() } }
            .onOpenURL { url in
                guard url.scheme == "daymark", url.host == "day", let id = UUID(uuidString: url.lastPathComponent) else { return }
                store.reload()
                if store.snapshot.events.contains(where: { $0.id == id }) { path = [id] }
            }
        }
    }
}

struct DayDetailView: View {
    @Bindable var store: DayStore
    let id: UUID
    @State private var editing = false
    @State private var error: String?
    private var event: DayRecord? { store.snapshot.events.first { $0.id == id } }
    var body: some View {
        ScrollView {
            if let event {
                VStack(spacing: 24) {
                    TimelineView(.periodic(from: .now, by: 60)) { context in
                        CalendarBookView(day: event, now: context.date).frame(width: 240, height: 240)
                    }.padding(.top, 20)
                    if event.time != nil {
                        Button(event.detailed ? "显示天数" : "显示天、时、分") {
                            var updated = event; updated.detailed.toggle()
                            do { try store.save(updated) } catch { self.error = error.localizedDescription }
                        }
                    }
                    Button(store.snapshot.defaultDayID == id ? "当前默认小组件日子" : "设为默认小组件日子") {
                        do { try store.setDefault(id) } catch { self.error = error.localizedDescription }
                    }.disabled(store.snapshot.defaultDayID == id || !store.canSave)
                    Text("长按桌面小组件 → 编辑小组件，也可单独选择日子。")
                        .font(.footnote).foregroundStyle(.secondary).multilineTextAlignment(.center)
                }.padding(.horizontal, 24)
            } else { ContentUnavailableView("日子不存在", systemImage: "calendar") }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("编辑") { editing = true }.disabled(event == nil || !store.canSave) } }
        .sheet(isPresented: $editing) { if let event { DayEditorView(store: store, existing: event) } }
        .alert("暂未保存", isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) { Button("好", role: .cancel) {} } message: { Text(error ?? "") }
    }
}
