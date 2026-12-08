import SwiftUI
import PhotosUI
import UniformTypeIdentifiers
import DaymarkCore

struct ProfileView: View {
    @AppStorage("daymark.haptics") private var hapticsEnabled = true
    @Bindable var store: DayStore
    @Binding var path: [DayRoute]
    var sharesAvatar = false
    var openLogin: () -> Void = {}
    @State private var photo: PhotosPickerItem?
    @State private var editingName = false
    @State private var error: String?
    var body: some View {
        let avatarURL = store.imageURL(store.snapshot.preferences.avatar)
        ScrollView {
            VStack(spacing: 24) {
                PhotosPicker(selection: $photo, matching: .images) {
                    Group {
                        if sharesAvatar { SharedAvatarSlot(slot: .profile, size: 78, file: avatarURL) }
                        else { AvatarView(file: avatarURL, size: 78) }
                    }
                        .overlay(alignment: .bottomTrailing) { if !sharesAvatar { Image(systemName: "camera.fill").font(.system(size: 10)).padding(6).background(DayDesign.paper, in: Circle()).foregroundStyle(DayDesign.accent) } }
                }.buttonStyle(.plain).accessibilityLabel(l("修改头像", "Change avatar")).accessibilityIdentifier("profile-avatar-picker").padding(.top, 16)
                Text(store.snapshot.preferences.name).font(.title2.weight(.semibold)).padding(.top, -8)
                Text(store.cloud.account?.username ?? l("未登录 · 游客", "Guest · Not signed in")).dayText(.caption).foregroundStyle(.secondary).padding(.top, -16)
                PaperGroup {
                    Button { editingName = true } label: {
                        SettingsRow(title: l("用户名", "Name")) { Text(store.snapshot.preferences.name).foregroundStyle(.secondary).lineLimit(1); RowChevron() }
                    }.buttonStyle(.plain).accessibilityIdentifier("edit-profile-name")
                    Hairline()
                    Button {
                        if store.cloud.account == nil { openLogin() } else { path.append(.backup) }
                    } label: {
                        SettingsRow(title: l("账号", "Account")) { Text(store.cloud.account?.username ?? l("未登录", "Not signed in")).foregroundStyle(.secondary); RowChevron() }
                    }.buttonStyle(.plain).accessibilityIdentifier("profile-login")
                    Hairline()
                    SettingsRow(title: l("日子", "Days")) { Text(String(store.snapshot.events.count)).foregroundStyle(.secondary) }
                }
                PaperGroup {
                    Button { path.append(.backup) } label: {
                        SettingsRow(title: l("数据同步", "Data sync")) { RowChevron() }
                    }.buttonStyle(.plain).accessibilityIdentifier("profile-sync")
                    Hairline()
                    Toggle(l("触感反馈", "Haptic feedback"), isOn: $hapticsEnabled)
                        .dayText(.body).frame(minHeight: DayDesign.rowHeight)
                        .accessibilityIdentifier("haptic-feedback")
                }
                Text(l("资料和日子可以离线使用，也可以随时导出完整备份。", "Your profile and days work offline. You can export a complete backup at any time.")).dayText(.caption).foregroundStyle(.secondary).frame(maxWidth: .infinity, alignment: .leading)
                if let error { Text(error).font(.footnote).foregroundStyle(.red) }
            }.padding(.horizontal, DayDesign.spacing).padding(.bottom, 24)
        }
        .sheet(isPresented: $editingName) {
            ProfileNameEditor(initialName: store.snapshot.preferences.name) { name in
                var value = store.snapshot.preferences; value.name = name
                try store.preferences(value)
                editingName = false
            }
        }
        .onChange(of: photo) { _, item in
            Task {
                do {
                    if let data = try await item?.loadTransferable(type: Data.self) {
                        var preferences = store.snapshot.preferences; preferences.avatar = try store.storePhoto(data)
                        try store.preferences(preferences)
                    }
                } catch { self.error = error.localizedDescription }
            }
        }
    }
}
private struct ProfileNameEditor: View {
    @State private var name: String
    @State private var error: String?
    @Environment(\.dismiss) private var dismiss
    @FocusState private var focused: Bool
    @Environment(\.dynamicTypeSize) private var typeSize
    let save: (String) throws -> Void
    init(initialName: String, save: @escaping (String) throws -> Void) {
        _name = State(initialValue: initialName); self.save = save
    }
    private var trimmed: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            DayTopBar {
                Button(l("取消", "Cancel")) { focused = false; dismiss() }
            } trailing: {
                Button(l("完成", "Done")) {
                    do {
                        focused = false
                        try save(trimmed)
                    } catch {
                        self.error = error.localizedDescription
                        DayHaptics.play(.error)
                    }
                }.disabled(trimmed.isEmpty || trimmed.count > 60).accessibilityIdentifier("save-profile-name")
            }.padding(.horizontal, -24)
            Text(l("修改用户名", "Edit name")).font(.title2.weight(.semibold))
            TextField(l("用户名", "Name"), text: $name).dayText(.body).focused($focused)
                .submitLabel(.done).onChange(of: name) { _, _ in error = nil }
                .padding(.vertical, 12).overlay(alignment: .bottom) { Hairline() }.accessibilityIdentifier("profile-name")
            Text(error ?? l("最多 60 个字符", "Up to 60 characters")).dayText(.caption).foregroundStyle(.secondary)
            Spacer()
        }.padding(24).background(DayDesign.canvas).presentationDetents(typeSize.isAccessibilitySize ? [.large] : [.height(320)]).presentationDragIndicator(.visible)
    }
}
struct LanguageView: View {
    @ScaledMetric(relativeTo: .body) private var previewHeight: CGFloat = 184
    @Bindable var store: DayStore
    private func translated(_ chinese: String, _ english: String) -> String {
        l(chinese, english, language: store.language)
    }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                Text(translated("选择语言", "Choose language")).font(.title2.weight(.semibold)).padding(.top, 20)
                PaperGroup {
                    ForEach(AppLanguage.allCases, id: \.self) { option in
                        Hairline()
                        Button {
                            guard store.language != option else { return }
                            store.perform { var p = store.snapshot.preferences; p.language = option; try store.preferences(p) }
                        } label: {
                            SettingsRow(title: option == .system ? translated("跟随系统", "System") : option == .zh ? "简体中文" : "English") {
                                Image(systemName: "checkmark").foregroundStyle(DayDesign.accent).opacity(store.language == option ? 1 : 0)
                            }
                        }.buttonStyle(.plain).accessibilityIdentifier("language-" + option.rawValue)
                    }
                }
                VStack(alignment: .leading, spacing: 12) {
                    GroupCaption(translated("切换示例", "Preview"))
                    CalendarBookView(day: languagePreview, language: store.language)
                        .frame(height: max(184, previewHeight))
                }
            }.padding(DayDesign.spacing)
        }
    }
    private var languagePreview: DayRecord {
        let calendar = Calendar(identifier: .gregorian)
        let date = calendar.date(byAdding: .day, value: 28, to: Date()) ?? Date()
        return DayRecord(name: translated("下一次旅行", "Next adventure"), kind: .countdown, date: CivilDate(date, calendar: calendar))
    }
}

struct AboutView: View {
    @State private var updates = AppUpdateChecker()
    @State private var showingResult = false
    @Bindable var store: DayStore
    @Binding var path: [DayRoute]
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                VStack(alignment: .leading, spacing: 8) {
                    BrandLockup(fontSize: 44)
                    Text("Days since. Days until.").dayText(.secondary).foregroundStyle(.secondary)
                }.padding(.top, 40).padding(.bottom, 12)
                PaperGroup {
                    Link(destination: URL(string: "mailto:example@example.com")!) {
                        SettingsRow(title: l("管理员邮箱", "Contact")) { Text("example@example.com").foregroundStyle(.secondary).dayText(.secondary).lineLimit(1).minimumScaleFactor(0.7) }
                    }.buttonStyle(.plain)
                    Hairline()
                    Button { check() } label: {
                        SettingsRow(title: l("检查更新", "Check for updates")) {
                            Image(systemName: "arrow.triangle.2.circlepath")
                                .symbolEffect(.rotate, options: .repeating, isActive: updates.isChecking)
                                .foregroundStyle(DayDesign.accent)
                        }
                    }.buttonStyle(.plain).disabled(updates.isChecking).accessibilityIdentifier("check-updates")
                    Hairline()
                    SettingsRow(title: l("版本", "Version")) {
                        Text(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "")
                            .foregroundStyle(.secondary)
                    }
                }
            }.padding(.horizontal, DayDesign.spacing).padding(.bottom, 24)
        }
        .alert(updates.title, isPresented: $showingResult) {
            switch updates.result {
            case .available:
                Button(l("稍后", "Later"), role: .cancel) {}
                Button(l("更新", "Update")) { Task { await updates.install(); showingResult = true } }
            case .failed:
                Button(l("取消", "Cancel"), role: .cancel) {}
                Button(l("重试", "Retry")) { check() }
            case .current, .delivered:
                Button(l("知道了", "OK"), role: .cancel) {}
            }
        } message: { Text(updates.message).accessibilityIdentifier("update-status") }
    }
    private func check() { Task { await updates.check(); showingResult = true } }
}
struct BackupDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    var data: Data
    init(data: Data) { self.data = data }
    init(configuration: ReadConfiguration) throws { data = configuration.file.regularFileContents ?? Data() }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper { FileWrapper(regularFileWithContents: data) }
}
struct BackupView: View {
    @Bindable var store: DayStore
    let openLogin: () -> Void
    @State private var exporting = false
    @State private var importing = false
    @State private var document: BackupDocument?
    @State private var pending: DayBackup?
    @State private var choosing = false
    @State private var confirmingPrevious = false
    @State private var error: String?
    var body: some View {
        SecondaryScreen(parent: l("个人信息", "Profile")) { EmptyView() } content: {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    VStack(alignment: .leading, spacing: 12) {
                        Text(l("数据同步", "Data sync")).font(.title2.weight(.semibold))
                        Text(l("保存一份完整记录。\n换了设备，日子也不会丢。", "Keep a complete copy.\nBring your days to a new device.")).dayText(.secondary).foregroundStyle(.secondary)
                    }.padding(.top, 20)
                    CloudSyncSettings(store: store, openLogin: openLogin)
                    PaperGroup {
                        GroupCaption(l("本机资料", "Local library"))
                        Text(l("\(store.snapshot.events.count) 个日子 · \(store.snapshot.events.reduce(0) { $0 + $1.chapters.count }) 个子日历", "\(store.snapshot.events.count) days · \(store.snapshot.events.reduce(0) { $0 + $1.chapters.count }) chapters"))
                            .dayText(.title).frame(maxWidth: .infinity, alignment: .leading)
                        Text(l("含日历样式与个人头像", "Includes calendar styles and profile photo")).dayText(.caption).foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, alignment: .leading).padding(.vertical, 12)
                    }
                    PaperGroup {
                        Button {
                            do { document = BackupDocument(data: try store.backup()); exporting = true }
                            catch { self.error = error.localizedDescription }
                        } label: { SettingsRow(title: l("导出备份", "Export backup")) { Image(systemName: "square.and.arrow.up").foregroundStyle(DayDesign.accent) } }.buttonStyle(.plain).accessibilityIdentifier("export-backup")
                        Hairline()
                        Button { importing = true } label: { SettingsRow(title: l("导入备份", "Import backup")) { Image(systemName: "square.and.arrow.down").foregroundStyle(DayDesign.accent) } }.buttonStyle(.plain).accessibilityIdentifier("import-backup")
                    }
                    if store.canRestorePrevious {
                        Button(role: .destructive) { confirmingPrevious = true } label: {
                            SettingsRow(title: l("恢复上一份本机资料", "Restore previous local library")) { RowChevron() }
                        }.buttonStyle(.plain)
                    }
                    Text(l("包含全部日子、子日历、样式、照片和个人资料。导入时可替换本机数据，或将两份数据都保留。", "Includes all days, chapters, styles, photos and your profile. Import can replace this device's library or keep both libraries.")).dayText(.caption).foregroundStyle(.secondary)
                    if let error { Text(error).font(.footnote).foregroundStyle(.red) }
                }.padding(DayDesign.spacing)
            }
        }
        .alert(l("恢复上一份本机资料？", "Restore previous local library?"), isPresented: $confirmingPrevious) {
            Button(l("取消", "Cancel"), role: .cancel) {}
            Button(l("恢复", "Restore"), role: .destructive) {
                do { try store.restorePreviousLibrary(); error = nil }
                catch { self.error = error.localizedDescription }
            }
        } message: {
            Text(l("当前损坏的文件会保留。恢复后会重新核对云端资料。", "The damaged file will be kept. The app will check your cloud library again after restoring."))
        }
        .fileExporter(isPresented: $exporting, document: document, contentType: .json, defaultFilename: "Daymark-backup") { result in
            switch result { case .success: store.message = l("备份已导出", "Backup exported"); case .failure(let e): error = e.localizedDescription }
        }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { result in
            do {
                let url = try result.get(); let allowed = url.startAccessingSecurityScopedResource(); defer { if allowed { url.stopAccessingSecurityScopedResource() } }
                let size = try url.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0
                guard size <= 75 * 1024 * 1024 else { throw DaymarkError.invalidSnapshot }
                pending = try DayBackup.decode(Data(contentsOf: url)); choosing = true
            } catch { self.error = error.localizedDescription }
        }
        .sheet(isPresented: $choosing, onDismiss: { pending = nil }) {
            DataChoiceSheet(title: l("导入备份", "Import backup"), first: l("两份都保留", "Keep both"), second: l("替换本机数据", "Replace local data"), explanation: store.cloud.account == nil
                ? l("替换前请先导出当前数据。", "Export your current data before replacing it.")
                : l("导入的修改会同步。替换本机数据也会同步删除被替换的记录，请先导出备份。", "Imported changes sync to other devices. Replacing the library also syncs deletions. Export a backup first.")) { restore(merge: $0) }
        }
    }
    private func restore(merge: Bool) {
        guard let pending else { return }
        do { try store.restore(pending, merge: merge); self.pending = nil; store.message = l("备份已导入", "Backup imported") }
        catch { self.error = error.localizedDescription }
    }
}
