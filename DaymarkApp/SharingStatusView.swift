import SwiftUI

struct SharingStatusView: View {
    @Bindable var store: DayStore
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationStack {
            List {
                Section("连接状态") {
                    Label(store.access.directory == nil ? "共享目录不可用" : "共享目录可用", systemImage: store.access.directory == nil ? "exclamationmark.circle" : "checkmark.circle")
                    if let issue = store.storageIssue { Text(issue).font(.footnote).foregroundStyle(.secondary) }
                    if let group = store.access.groupID {
                        LabeledContent("App Group") { Text(group).font(.caption.monospaced()).textSelection(.enabled) }
                    }
                    LabeledContent("App 保存版本", value: String(store.snapshot.revision.uuidString.prefix(8)))
                    if let receipt = store.receipt {
                        LabeledContent("小组件读取版本", value: String(receipt.revision.uuidString.prefix(8)))
                        LabeledContent("最近读取") { Text(receipt.readAt, style: .relative) }
                        Text(receipt.revision == store.snapshot.revision ? "小组件已读取当前数据" : "小组件正在等待系统刷新")
                            .font(.footnote).foregroundStyle(.secondary)
                    } else {
                        Text("尚未收到小组件读取记录。添加桌面小组件后，返回此处检查。")
                            .font(.footnote).foregroundStyle(.secondary)
                    }
                    Button("重新检查并请求刷新") { store.refreshWidgets() }
                }
                Section("添加小组件") {
                    Text("长按主屏幕，选择「编辑 → 添加小组件」，搜索 Daymark，添加小号小组件。")
                    Text("长按小组件 → 编辑小组件，可选择一个日子。留空使用 App 内设置的默认日子。")
                }
                Section("SideStore 验证") {
                    Text("安装 IPA 时保留 DaymarkWidget 扩展。首次验证：保存一个日子，在主屏幕查看，再回来核对上方两份版本号。")
                    Text("续签和更新请覆盖原 App，不要先卸载。验证续签后日子仍在、小组件仍可读取。")
                    Text("小组件刷新由 iOS 调度；点击刷新不代表立即执行。此版本用于验证原生与侧载链路，完整页面正在移植。")
                }.font(.footnote).foregroundStyle(.secondary)
            }
            .navigationTitle("小组件连接").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("完成") { dismiss() } } }
        }
    }
}
