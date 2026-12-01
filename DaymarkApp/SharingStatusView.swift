import SwiftUI

struct SharingStatusView: View {
    @Bindable var store: DayStore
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
        }
    }
    private func step(_ number: String, _ title: String) -> some View {
        HStack(alignment: .center, spacing: 14) {
            Text(number).font(.system(size: 12)).foregroundStyle(DayDesign.accent).frame(width: 24, height: 24).background(DayDesign.accent.opacity(0.08), in: Circle())
            Text(title).font(.system(size: 16)).frame(maxWidth: .infinity, alignment: .leading)
        }.frame(minHeight: 68)
    }
}
