import SwiftUI
import DaymarkCore

struct SharingStatusView: View {
    @Bindable var store: DayStore
    @State private var resolving = false
    @State private var profileRoute: WidgetProfileRoute?
    @State private var showsConnectionDetails = false
    var body: some View {
        Group {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    VStack(alignment: .leading, spacing: 12) {
                        Text(l("小组件", "Widgets")).font(.title2.weight(.semibold))
                        Text(l("让在意的日子，留在主屏幕。", "Keep the days that matter on your Home Screen.")).dayText(.secondary).foregroundStyle(.secondary)
                    }.padding(.top, 20)
                    if let day = store.snapshot.events.first(where: { $0.id == store.snapshot.defaultDayID }) ?? store.snapshot.events.first {
                        CalendarBookView(day: day, assetDirectory: store.assets, language: store.language, density: .widget)
                            .frame(width: 170, height: 170).clipShape(RoundedRectangle(cornerRadius: 24))
                            .frame(maxWidth: .infinity)
                    }
                    PaperGroup {
                        Menu {
                            ForEach(store.snapshot.events) { day in
                                Button {
                                    guard day.id != store.snapshot.defaultDayID else { return }
                                    store.perform { try store.setDefault(day.id) }
                                } label: {
                                    if day.id == defaultDay?.id { Label(day.name, systemImage: "checkmark") }
                                    else { Text(day.name) }
                                }
                            }
                        } label: {
                            SettingsRow(title: l("默认展示日子", "Default day")) {
                                Text(defaultDay?.name ?? l("暂无日子", "No days yet"))
                                    .foregroundStyle(DayDesign.accent).lineLimit(1).truncationMode(.tail)
                                Image(systemName: "chevron.up.chevron.down")
                                    .font(.system(size: 11)).foregroundStyle(DayDesign.accent)
                            }
                        }.buttonStyle(.plain).frame(maxWidth: .infinity)
                            .disabled(store.snapshot.events.isEmpty).accessibilityIdentifier("default-widget-day")
                    }
                    Text(l("桌面小组件未选择已保存的小组件或日子时，展示这个日子。已单独设置的小组件不受影响。", "Used when no saved widget or day is selected. Individually customized widgets stay unchanged.")).dayText(.caption).foregroundStyle(.secondary)
                    GuideSteps()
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
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text(l("我的小组件", "My widgets")).dayText(.body)
                            Spacer()
                            Text(String(store.snapshot.widgetProfiles.count)).dayText(.caption).foregroundStyle(.secondary)
                        }
                        PaperGroup {
                            ForEach(store.snapshot.widgetProfiles) { profile in
                                Button { profileRoute = WidgetProfileRoute(existing: profile) } label: {
                                    SettingsRow(title: profile.name, subtitle: profileSummary(profile)) { RowChevron() }
                                }.buttonStyle(.plain).accessibilityIdentifier("widget-profile-" + profile.name)
                                Hairline()
                            }
                            Button { profileRoute = WidgetProfileRoute(existing: nil) } label: {
                                SettingsRow(title: l("新建小组件", "New widget")) { Image(systemName: "plus").foregroundStyle(DayDesign.accent) }
                            }.buttonStyle(.plain).disabled(store.snapshot.events.isEmpty).accessibilityIdentifier("add-widget-profile")
                        }
                        Text(l("这里显示你创建的小组件。创建后，可在主屏幕添加并选择它。", "Your saved widgets appear here. Add a Daymark widget to your Home Screen, then select one.")).dayText(.caption).foregroundStyle(.secondary)
                    }
                    Text(l("在桌面编辑小组件时，可以选择已保存的小组件或直接选择日子。显示方式可跟随 App，也可在桌面单独设置。点击小组件进入对应日子。", "In the Home Screen editor, choose a saved widget or select a day directly. Follow the app’s display settings or choose a format on the Home Screen. Tap the widget to open its day.")).dayText(.caption).foregroundStyle(.secondary)
                    Text(l("一个小组件展示一个日子，显示方式可以分别设置。系统安排刷新时间，App 保存后会主动请求更新。", "Each widget shows one day with its own time format. iOS schedules refreshes; saving a day requests an update.")).dayText(.caption).foregroundStyle(.secondary)
                    if let issue = store.access.issue { Text(issue).dayText(.caption).foregroundStyle(.secondary) }
                    PaperGroup {
                        Button { showsConnectionDetails.toggle() } label: {
                            SettingsRow(title: l("连接详情", "Connection details")) {
                                Image(systemName: showsConnectionDetails ? "chevron.up" : "chevron.down")
                                    .foregroundStyle(DayDesign.accent).accessibilityHidden(true)
                            }
                        }.buttonStyle(.plain).accessibilityIdentifier("widget-connection-details")
                            .accessibilityValue(showsConnectionDetails ? l("已展开", "Expanded") : l("已折叠", "Collapsed"))
                        if showsConnectionDetails {
                            Hairline()
                            VStack(alignment: .leading, spacing: 12) {
                                if let group = store.access.groupID { Text(group).textSelection(.enabled) }
                                Text(l("保存版本：", "Saved revision: ") + String(store.snapshot.revision.uuidString.prefix(8)))
                                    .accessibilityIdentifier("widget-connection-revision")
                                if let receipt = store.receipt { Text(l("小组件读取：", "Widget read: ") + String(receipt.revision.uuidString.prefix(8))) }
                                Text(l("SideStore 安装时保留小组件扩展。续签和更新请覆盖安装，不要先卸载。", "Keep the widget extension when installing with SideStore. Renew or update in place without uninstalling."))
                            }.dayText(.caption).foregroundStyle(DayDesign.secondaryInk)
                                .padding(.vertical, 12).frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                }.padding(DayDesign.spacing)
            }
        } .sheet(isPresented: $resolving) {
            DataChoiceSheet(title: l("小组件数据", "Widget library"), first: l("使用本机数据", "Use local data"), second: l("使用共享数据", "Use shared data"), explanation: l("请先导出当前备份。被替换的原文件会保留；两份都保留请使用备份合并。", "Export a backup first. Replaced files are retained. To keep both, merge using backup import.")) { useLocal in
                store.perform { try store.resolveStorageConflict(useLocal: useLocal) }
            }
        }
        .sheet(item: $profileRoute) { route in
            WidgetProfileEditor(store: store, existing: route.existing).id(route.id)
                .environment(\.navigationReturn, NavigationReturnAction(item: $profileRoute, expectedID: route.id))
        }
    }
    private var defaultDay: DayRecord? {
        store.snapshot.events.first(where: { $0.id == store.snapshot.defaultDayID }) ?? store.snapshot.events.first
    }
    private func profileSummary(_ profile: WidgetProfile) -> String {
        guard let day = store.snapshot.events.first(where: { $0.id == profile.dayID }) else {
            return l("未选择日子", "No day selected")
        }
        let format = day.time != nil && profile.detailed ? l("天 · 时 · 分", "Days · hours · minutes") : l("天数", "Days")
        return day.name + " · " + format
    }

}

/// The presentation and its payload change atomically, including the first edit after launch.
private struct WidgetProfileRoute: Identifiable {
    let id = UUID()
    let existing: WidgetProfile?
}

/// The guide and connection surfaces use one 16/12/24 spacing and 14/12 type system.
struct GuideSteps: View {
    var body: some View {
        PaperGroup {
            step("01", l("长按主屏幕空白处", "Hold an empty area on the Home Screen"), l("进入主屏幕编辑状态", "Enter Home Screen editing"))
            Hairline()
            step("02", l("轻点“编辑” → “添加小组件”", "Tap Edit → Add Widget"), l("找到 Daymark，添加小号组件", "Find Daymark and add a small widget"))
            Hairline()
            step("03", l("长按组件，选择编辑", "Hold the widget, then choose Edit"), l("选择已保存的小组件，或直接选择日子", "Choose a saved widget, or select a day directly"))
        }
    }
    private func step(_ number: String, _ title: String, _ subtitle: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text(number).dayText(.caption).foregroundStyle(DayDesign.accent)
            VStack(alignment: .leading, spacing: 12) {
                Text(title).dayText(.secondary)
                Text(subtitle).dayText(.caption).foregroundStyle(.secondary)
            }.frame(maxWidth: .infinity, alignment: .leading)
        }.padding(16)
    }
}

struct WidgetProfileEditor: View {
    @Bindable var store: DayStore
    let existing: WidgetProfile?
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var dayID: UUID?
    @State private var detailed = true
    @State private var error: String?
    @State private var deleting = false
    @State private var confirmingDiscard = false
    @State private var baseline: WidgetProfile?
    @FocusState private var nameFocused: Bool
    @Environment(\.dynamicTypeSize) private var typeSize
    private var selectedDay: DayRecord? {
        guard var day = store.snapshot.events.first(where: { $0.id == dayID }) else { return nil }
        day.detailed = detailed
        return day
    }
    private var hasChanges: Bool {
        guard let baseline else { return false }
        return name != baseline.name || dayID != baseline.dayID || detailed != baseline.detailed
    }
    var body: some View {
        SecondaryScreen(parent: l("小组件", "Widgets"), backAttempt: hasChanges ? { nameFocused = false; confirmingDiscard = true } : nil) {
            Button(l("保存", "Save")) {
                guard let dayID else { return }
                do {
                    try store.saveWidget(WidgetProfile(id: existing?.id ?? UUID(), name: name.trimmingCharacters(in: .whitespacesAndNewlines), dayID: dayID, detailed: detailed))
                    nameFocused = false; dismiss()
                } catch {
                    self.error = error.localizedDescription
                    DayHaptics.play(.error)
                }
            }.disabled(dayID == nil || name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty).accessibilityIdentifier("save-widget-profile")
        } content: {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    Text(existing == nil ? l("新建小组件", "New widget") : l("编辑小组件", "Edit widget")).font(.title2.weight(.semibold)).padding(.top, 20)
                    if let day = selectedDay {
                        CalendarBookView(day: day, assetDirectory: store.assets, language: store.language, density: .widget)
                            .frame(width: typeSize.isAccessibilitySize ? 260 : 170, height: typeSize.isAccessibilitySize ? 260 : 170)
                            .clipShape(RoundedRectangle(cornerRadius: 24)).frame(maxWidth: .infinity)
                    }
                    PaperGroup {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(l("小组件名称", "Widget name")).dayText(.caption).foregroundStyle(.secondary)
                            TextField(l("小组件名称", "Widget name"), text: $name).dayText(.body).focused($nameFocused).frame(minHeight: 44).accessibilityIdentifier("widget-profile-name")
                        }.padding(.vertical, 12)
                        Hairline()
                        Picker(l("展示日子", "Day"), selection: $dayID) {
                            ForEach(store.snapshot.events) { event in Text(event.name).tag(Optional(event.id)) }
                        }.pickerStyle(.menu).dayText(.body).frame(minHeight: 64).tint(DayDesign.accent).accessibilityIdentifier("widget-profile-day")
                        Hairline()
                        Toggle(l("显示完整时间", "Show full time"), isOn: $detailed).dayText(.body).frame(minHeight: 64)
                            .tint(DayDesign.accent).disabled(selectedDay?.time == nil).accessibilityIdentifier("widget-profile-detailed")
                    }
                    Text(l("仅精确到时分的日子支持完整时间。桌面选择“跟随 App 设置”时会使用这里的显示方式。", "Full time requires a day with an exact time. Choose Follow App Settings on the Home Screen to use this format.")).dayText(.secondary).foregroundStyle(.secondary)
                    if let error { Text(error).dayText(.caption).foregroundStyle(.red) }
                    if existing != nil {
                        Button(l("删除小组件", "Delete widget"), role: .destructive) { nameFocused = false; deleting = true }.frame(minHeight: 44)
                    }
                }.padding(.horizontal, DayDesign.spacing).padding(.bottom, 24)
            }.scrollDismissesKeyboard(.interactively)
        }.modifier(UnsavedDraftProtection(store: store, hasChanges: hasChanges, dismissBeforeNavigation: true))
        .interactiveDismissDisabled(hasChanges)
        .alert(l("放弃未保存的修改？", "Discard unsaved changes?"), isPresented: $confirmingDiscard) {
            Button(l("放弃修改", "Discard changes"), role: .destructive) { dismiss() }
            Button(l("继续编辑", "Keep editing"), role: .cancel) {}
        }
        .alert(l("删除这个小组件？", "Delete this widget?"), isPresented: $deleting) {
            Button(l("取消", "Cancel"), role: .cancel) {}
            Button(l("删除", "Delete"), role: .destructive) { if let existing { store.perform { try store.deleteWidget(existing.id); dismiss() } } }
        }.onAppear {
            guard baseline == nil else { return }
            name = existing?.name ?? l("小组件 ", "Widget ") + String(store.snapshot.widgetProfiles.count + 1)
            dayID = existing?.dayID ?? store.snapshot.defaultDayID ?? store.snapshot.events.first?.id
            detailed = existing?.detailed ?? true
            if let dayID { baseline = WidgetProfile(id: existing?.id ?? UUID(), name: name, dayID: dayID, detailed: detailed) }
        }
    }
}
