import SwiftUI
import DaymarkCore

struct CloudSyncSettings: View {
    let store: DayStore
    let openLogin: () -> Void
    @State private var deviceToRevoke: SyncDevice?
    @State private var conflict: CloudChange?
    @State private var showConflict = false
    private var cloud: CloudSync { store.cloud }

    var body: some View {
        PaperGroup {
            SettingsRow(title: l("云同步", "Cloud sync")) {
                Text(cloud.account?.username ?? l("尚未连接", "Not connected"))
                    .foregroundStyle(.secondary)
            }
            Hairline()
            if let account = cloud.account {
                syncActions
                ForEach(cloud.conflicts, id: \.key) { change in
                    Hairline()
                    Button { conflict = change; showConflict = true } label: {
                        SettingsRow(title: conflictName(change)) {
                            Text(l("处理冲突", "Resolve conflict")).foregroundStyle(DayDesign.accent)
                        }
                    }.buttonStyle(.plain).disabled(cloud.busy)
                }
                Hairline()
                DisclosureGroup(l("已登录设备", "Signed-in devices")) {
                    ForEach(cloud.devices) { device in
                        Button { deviceToRevoke = device } label: {
                            SettingsRow(title: device.name) {
                                Text(device.id == account.deviceID ? l("退出登录", "Sign out") : l("撤销登录", "Revoke"))
                                    .foregroundStyle(DayDesign.accent)
                            }
                        }.buttonStyle(.plain).disabled(cloud.busy)
                    }
                }.dayText(.body).padding(.vertical, 16)
                    .task(id: account.deviceID) { await cloud.loadDevices() }
            } else {
                Button(action: openLogin) {
                    SettingsRow(title: l("登录账号", "Sign in")) { RowChevron() }
                }.buttonStyle(.plain).accessibilityIdentifier("sync-sign-in")
                Text(l("登录账号后可在多台设备同步。当前资料保存在本机。", "Sign in to sync across devices. Your library is available on this device."))
                    .dayText(.caption).foregroundStyle(.secondary).padding(.vertical, 16)
            }
            if let error = cloud.error { Text(error).dayText(.caption).foregroundStyle(.red).padding(.bottom, 12) }
        }
        .accessibilityIdentifier("cloud-sync-status")
        .alert(l("选择要保留的版本", "Choose a version to keep"), isPresented: $showConflict, presenting: conflict) { change in
            Button(l("保留此设备版本", "Keep this device's version")) {
                Task { await cloud.resolve(change, keepLocal: true, store: store) }
            }
            Button(l("使用云端版本", "Use cloud version"), role: .destructive) {
                Task { await cloud.resolve(change, keepLocal: false, store: store) }
            }
            Button(l("取消", "Cancel"), role: .cancel) {}
        } message: { change in
            Text(l("此设备：\(description(localValue(change)))\n云端：\(description(change.value))",
                   "This device: \(description(localValue(change)))\nCloud: \(description(change.value))"))
        }
        .alert(item: $deviceToRevoke) { device in
            Alert(title: Text(l("撤销设备登录？", "Revoke device sign-in?")),
                  message: Text(device.name),
                  primaryButton: .destructive(Text(l("撤销", "Revoke"))) { Task { await cloud.revokeDevice(device.id) } },
                  secondaryButton: .cancel())
        }
    }

    private var syncActions: some View {
        Group {
            Button {
                Task { await cloud.sync(store) }
            } label: {
                SettingsRow(title: l("立即同步", "Sync now")) {
                    if cloud.busy { ProgressView() }
                    else { Image(systemName: "arrow.trianglehead.clockwise.rotate.90").foregroundStyle(DayDesign.accent) }
                }
            }.buttonStyle(.plain).disabled(cloud.busy || !store.canSync)
            if store.unresolvedStorageConflict {
                Text(l("请先在小组件连接页选择要使用的本机资料。", "Choose your local library in widget connection settings to resume syncing."))
                    .dayText(.caption).foregroundStyle(.secondary).padding(.bottom, 12)
            }
            HStack {
                if let date = cloud.lastSuccess {
                    Text(l("上次同步", "Last sync"))
                    Text(date.formatted(date: .abbreviated, time: .shortened))
                }
                Spacer()
                let pending = cloud.pendingCount(store)
                if pending > 0 { Text(l("\(pending) 项待同步", "\(pending) pending")) }
            }.dayText(.caption).foregroundStyle(.secondary).padding(.bottom, 12)
        }
    }

    private func localValue(_ change: CloudChange) -> CloudValue {
        store.snapshot.cloudValue(for: change.key, known: change) ?? .deleted
    }

    private func conflictName(_ change: CloudChange) -> String {
        if case .deleted = change.value { return description(localValue(change)) }
        return description(change.value, summary: true)
    }

    private func description(_ value: CloudValue, summary: Bool = false) -> String {
        switch value {
        case .record(let record):
            if summary { return record.name }
            let date = String(format: "%04d.%02d.%02d", record.date.year, record.date.month, record.date.day)
            let time = record.time.map { String(format: " %02d:%02d", $0.hour, $0.minute) } ?? ""
            let kind = record.kind == .countdown ? l("倒数日", "Countdown") : l("记录日", "Record")
            let note = record.note.isEmpty ? "" : " · \(record.note.prefix(60))"
            return "\(record.name) · \(kind) · \(date)\(time)\(note)"
        case .profile(let profile):
            if summary { return l("个人资料", "Profile") }
            let avatar = profile.avatar == nil ? l("无头像", "No avatar") : l("有头像", "Has avatar")
            return "\(profile.name) · \(avatar)"
        case .order(let order):
            if summary { return l("日子顺序", "Day order") }
            let names = Dictionary(uniqueKeysWithValues: store.snapshot.events.map { ($0.id, $0.name) })
            let first = order.ids.prefix(4).compactMap { names[$0] }.joined(separator: " → ")
            return first.isEmpty ? l("\(order.ids.count) 个日子", "\(order.ids.count) days") : first
        case .deleted: return l("已删除", "Deleted")
        }
    }
}
