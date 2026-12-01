import SwiftUI
import DaymarkCore

struct SharingStatusView: View {
    @Bindable var store: DayStore
    @State private var resolving = false
    @State private var editingProfile = false
    @State private var selectedProfile: WidgetProfile?
    var body: some View {
        SecondaryScreen(parent: l("关于", "About")) { EmptyView() } content: {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    PaperGroup {
                        Text(l("添加到主屏幕", "Add to Home Screen")).font(.system(size: 12)).foregroundStyle(.secondary).padding(.vertical, 16).frame(maxWidth: .infinity, alignment: .leading)
                        Hairline()
                        step("1", l("长按主屏幕，点击编辑", "Hold the Home Screen, then tap Edit"))
                        Hairline()
                        step("2", l("添加小组件，搜索 Daymark", "Add Widget and search for Daymark"))
                        Hairline()
                        step("3", l("添加小号小组件，长按选择日子", "Add the small widget; hold to choose a day"))
                    }
                    PaperGroup {
                        SettingsRow(title: l("共享状态", "Shared storage")) {
                            Text(store.access.directory == store.directory ? l("已连接", "Connected") : l("本机保存", "Local only")).foregroundStyle(.secondary)
                        }
                        Hairline()
                        Button { store.refreshWidgets(); store.message = l("已请求系统刷新", "Refresh requested") } label: {
                            SettingsRow(title: l("刷新小组件", "Refresh widgets")) { Image(systemName: "arrow.clockwise").foregroundStyle(DayDesign.accent) }
                        }.buttonStyle(.plain)
                    }
                    if store.access.directory != nil && store.access.directory != store.directory {
                        Button(l("处理两份数据", "Resolve the two libraries")) { resolving = true }
                    }
                    PaperGroup {
                        ForEach(store.snapshot.widgetProfiles) { profile in
                            Button { selectedProfile = profile; editingProfile = true } label: {
                                SettingsRow(title: profile.name) { Image(systemName: "chevron.right").font(.system(size: 11)).foregroundStyle(.tertiary) }
                            }.buttonStyle(.plain)
                            Hairline()
                        }
                        Button { selectedProfile = nil; editingProfile = true } label: {
                            SettingsRow(title: l("添加显示配置", "Add display configuration")) { Image(systemName: "plus").foregroundStyle(DayDesign.accent) }
                        }.buttonStyle(.plain).disabled(store.snapshot.events.isEmpty).accessibilityIdentifier("add-widget-profile")
                    }
                    Text(l("为每个桌面小组件选择不同的显示配置，即可分别点击切换详细时间并保持。使用同一个配置的小组件共享显示方式。仅精确到时分的日子可点击切换。", "Choose a different configuration for each widget to toggle and keep its own time format. Widgets using the same configuration share the format. Only days with an exact time can toggle.")).font(.system(size: 12)).foregroundStyle(.secondary)
                    Text(l("一个小组件展示一个日子，显示方式可以分别设置。系统安排刷新时间，App 保存后会主动请求更新。", "Each widget shows one day with its own time format. iOS schedules refreshes; saving a day requests an update.")).font(.system(size: 12)).foregroundStyle(.secondary)
                    if let issue = store.access.issue { Text(issue).font(.system(size: 12)).foregroundStyle(.secondary) }
                    DisclosureGroup(l("连接详情", "Connection details")) {
                        VStack(alignment: .leading, spacing: 12) {
                            if let group = store.access.groupID { Text(group).textSelection(.enabled) }
                            Text(l("保存版本：", "Saved revision: ") + String(store.snapshot.revision.uuidString.prefix(8)))
                            if let receipt = store.receipt { Text(l("小组件读取：", "Widget read: ") + String(receipt.revision.uuidString.prefix(8))) }
                            Text(l("SideStore 安装时保留小组件扩展。续签和更新请覆盖安装，不要先卸载。", "Keep the widget extension when installing with SideStore. Renew or update in place without uninstalling."))
                        }.font(.system(size: 12)).foregroundStyle(.secondary).padding(.top, 12).frame(maxWidth: .infinity, alignment: .leading)
                    }.font(.system(size: 14))
                }.padding(22)
            }
        }.confirmationDialog(l("选择用于小组件的数据", "Choose the widget library"), isPresented: $resolving, titleVisibility: .visible) {
            Button(l("使用本机数据", "Use local data")) { store.perform { try store.resolveStorageConflict(useLocal: true) } }
            Button(l("使用共享数据", "Use shared data")) { store.perform { try store.resolveStorageConflict(useLocal: false) } }
        } message: { Text(l("请先导出当前备份。被替换的原数据文件会保留；如需两份都保留，请先通过备份合并。", "Export a backup first. Replaced files are retained. To keep both, merge using backup import first.")) }
        .sheet(isPresented: $editingProfile) { WidgetProfileEditor(store: store, existing: selectedProfile) }
    }
    private func step(_ number: String, _ title: String) -> some View {
        HStack(alignment: .center, spacing: 14) {
            Text(number).font(.system(size: 12)).foregroundStyle(DayDesign.accent).frame(width: 24, height: 24).background(DayDesign.accent.opacity(0.08), in: Circle())
            Text(title).font(.system(size: 16)).frame(maxWidth: .infinity, alignment: .leading)
        }.frame(minHeight: 68)
    }
}

struct WidgetProfileEditor: View {
    @Bindable var store: DayStore
    let existing: WidgetProfile?
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var dayID: UUID?
    @State private var detailed = false
    @State private var error: String?
    @State private var deleting = false
    var body: some View {
        NavigationStack {
            Form {
                TextField(l("配置名称", "Configuration name"), text: $name)
                Picker(l("日子", "Day"), selection: $dayID) {
                    ForEach(store.snapshot.events) { event in Text(event.name).tag(Optional(event.id)) }
                }
                Toggle(l("显示天、时、分", "Show days, hours, minutes"), isOn: $detailed)
                if let error { Text(error).foregroundStyle(.red) }
                if let existing {
                    Button(l("删除配置", "Delete configuration"), role: .destructive) { deleting = true }
                }
            }
            .navigationTitle(l("显示配置", "Widget configuration")).navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(l("取消", "Cancel")) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(l("保存", "Save")) {
                        guard let dayID else { return }
                        do { try store.saveWidget(WidgetProfile(id: existing?.id ?? UUID(), name: name.trimmingCharacters(in: .whitespacesAndNewlines), dayID: dayID, detailed: detailed)); dismiss() }
                        catch { self.error = error.localizedDescription }
                    }.disabled(dayID == nil || name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }.confirmationDialog(l("删除这个显示配置？", "Delete this configuration?"), isPresented: $deleting, titleVisibility: .visible) {
            Button(l("删除", "Delete"), role: .destructive) { if let existing { store.perform { try store.deleteWidget(existing.id); dismiss() } } }
        }.onAppear {
            name = existing?.name ?? l("小组件_", "Widget_") + String(store.snapshot.widgetProfiles.count + 1)
            dayID = existing?.dayID ?? store.snapshot.defaultDayID ?? store.snapshot.events.first?.id
            detailed = existing.map { WidgetDisplayStore(directory: store.directory).detailed(for: $0.id, fallback: $0.detailed) } ?? false
        }
    }
}
