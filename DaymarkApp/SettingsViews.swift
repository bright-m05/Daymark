import SwiftUI
import PhotosUI
import UniformTypeIdentifiers
import DaymarkCore

struct ProfileView: View {
    @AppStorage("daymark.haptics") private var hapticsEnabled = true
    @Bindable var store: DayStore
    var sharesAvatar = false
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
                Text(l("本机资料", "Local profile")).dayText(.caption).foregroundStyle(.secondary).padding(.top, -16)
                PaperGroup {
                    Button { editingName = true } label: {
                        SettingsRow(title: l("用户名", "Name")) { Text(store.snapshot.preferences.name).foregroundStyle(.secondary).lineLimit(1); RowChevron() }
                    }.buttonStyle(.plain).accessibilityIdentifier("edit-profile-name")
                    Hairline()
                    SettingsRow(title: l("账号", "Account")) { Text(l("本机使用", "On this device")).foregroundStyle(.secondary) }
                    Hairline()
                    SettingsRow(title: l("日子", "Days")) { Text(String(store.snapshot.events.count)).foregroundStyle(.secondary) }
                }
                PaperGroup {
                    Toggle(l("触感反馈", "Haptic feedback"), isOn: $hapticsEnabled)
                        .dayText(.body).frame(minHeight: DayDesign.rowHeight)
                        .accessibilityIdentifier("haptic-feedback")
                }
                Text(l("资料和日子保存在这台设备。使用完整备份可迁移到其他设备。", "Your profile and days stay on this device. Use a full backup to move them to another device.")).dayText(.caption).foregroundStyle(.secondary).frame(maxWidth: .infinity, alignment: .leading)
                if let error { Text(error).font(.footnote).foregroundStyle(.red) }
            }.padding(.horizontal, DayDesign.spacing).padding(.bottom, 24)
        }
        .sheet(isPresented: $editingName) {
            ProfileNameEditor(initialName: store.snapshot.preferences.name) { name in
                var value = store.snapshot.preferences; value.name = name
                try store.preferences(value)
                DayHaptics.play(.success)
                editingName = false
            }
        }
        .onChange(of: photo) { _, item in
            Task {
                do {
                    if let data = try await item?.loadTransferable(type: Data.self) {
                        var preferences = store.snapshot.preferences; preferences.avatar = try store.storePhoto(data)
                        try store.preferences(preferences)
                        DayHaptics.play(.success)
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
                    do { focused = false; try save(trimmed) } catch { self.error = error.localizedDescription }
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
                            store.perform(feedback: .selection) { var p = store.snapshot.preferences; p.language = option; try store.preferences(p) }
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
                    Button { path.append(.widgets) } label: {
                        SettingsRow(title: l("小组件", "Widgets")) { chevron }
                    }.buttonStyle(.plain).accessibilityIdentifier("about-widgets")
                    Hairline()
                    Button { path.append(.backup) } label: {
                        SettingsRow(title: l("数据备份", "Data backup")) { chevron }
                    }.buttonStyle(.plain).accessibilityIdentifier("about-backup")
                    Hairline()
                    Link(destination: URL(string: "mailto:example@example.com")!) {
                        SettingsRow(title: l("管理员邮箱", "Contact")) { Text("example@example.com").foregroundStyle(.secondary).dayText(.secondary).lineLimit(1).minimumScaleFactor(0.7) }
                    }.buttonStyle(.plain)
                    Hairline()
                    Button { Task { await updates.check() } } label: {
                        SettingsRow(title: l("检查更新", "Check for updates")) {
                            if updates.isChecking { ProgressView() } else { chevron }
                        }
                    }.buttonStyle(.plain).disabled(updates.isChecking).accessibilityIdentifier("check-updates")
                    Hairline()
                    SettingsRow(title: l("版本", "Version")) {
                        Text(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.4.0").foregroundStyle(.secondary)
                    }
                }
                VStack(alignment: .leading, spacing: 12) {
                    Text(l("新版本由 SideStore 下载并安装，可能需要在 SideStore 中确认。", "SideStore downloads and installs new versions and may ask for confirmation."))
                        .dayText(.caption).foregroundStyle(.secondary)
                    if let message = updates.message {
                        Text(message).dayText(.secondary).foregroundStyle(.secondary).accessibilityIdentifier("update-status")
                    }
                    if let url = updates.downloadURL {
                        PaperGroup {
                            Link(destination: url) {
                                SettingsRow(title: l("下载安装包", "Download IPA")) { Image(systemName: "arrow.down.circle") }
                            }.buttonStyle(.plain)
                            if let domesticURL = updates.domesticDownloadURL {
                                Hairline()
                                Link(destination: domesticURL) {
                                    SettingsRow(title: l("国内备用下载", "Gitee download")) { Image(systemName: "arrow.down.circle") }
                                }.buttonStyle(.plain).accessibilityIdentifier("domestic-update-download")
                            }
                            if let backupURL = updates.backupDownloadURL {
                                Hairline()
                                Link(destination: backupURL) {
                                    SettingsRow(title: l("备用下载", "Backup download")) { Image(systemName: "arrow.down.circle") }
                                }.buttonStyle(.plain).accessibilityIdentifier("backup-update-download")
                            }
                        }
                    } else if updates.showReleases {
                        PaperGroup {
                            Link(destination: AppRelease.releasesURL) {
                                SettingsRow(title: l("查看发布页面", "View releases")) { chevron }
                            }.buttonStyle(.plain)
                            Hairline()
                            Link(destination: AppRelease.domesticReleasesURL) {
                                SettingsRow(title: l("国内发布页面", "Gitee releases")) { chevron }
                            }.buttonStyle(.plain).accessibilityIdentifier("domestic-update-releases")
                        }
                    }
                }
            }.padding(.horizontal, DayDesign.spacing).padding(.bottom, 24)
        }
    }
    private var chevron: some View { RowChevron() }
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
    @State private var exporting = false
    @State private var importing = false
    @State private var document: BackupDocument?
    @State private var pending: DayBackup?
    @State private var choosing = false
    @State private var error: String?
    var body: some View {
        SecondaryScreen(parent: l("关于", "About")) { EmptyView() } content: {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    VStack(alignment: .leading, spacing: 12) {
                        Text(l("数据备份", "Data backup")).font(.title2.weight(.semibold))
                        Text(l("保存一份完整记录。\n换了设备，日子也不会丢。", "Keep a complete copy.\nBring your days to a new device.")).dayText(.secondary).foregroundStyle(.secondary)
                    }.padding(.top, 20)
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
                    Text(l("包含全部日子、子日历、样式、照片和个人资料。导入时可替换本机数据，或将两份数据都保留。", "Includes all days, chapters, styles, photos and your profile. Import can replace this device's library or keep both libraries.")).dayText(.caption).foregroundStyle(.secondary)
                    Text(l("当前为本地版本，不会自动上传数据。请将备份保存到你信任的位置。", "This local version does not upload your data. Save backups somewhere you trust.")).dayText(.caption).foregroundStyle(.secondary)
                    if let error { Text(error).font(.footnote).foregroundStyle(.red) }
                }.padding(DayDesign.spacing)
            }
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
        .confirmationDialog(l("如何导入备份？", "How should this backup be imported?"), isPresented: $choosing, titleVisibility: .visible) {
            Button(l("两份都保留", "Keep both")) { restore(merge: true) }
            Button(l("替换本机数据", "Replace local data"), role: .destructive) { restore(merge: false) }
            Button(l("取消", "Cancel"), role: .cancel) { pending = nil }
        } message: { Text(l("替换前请先导出当前数据。", "Export your current data before replacing it.")) }
    }
    private func restore(merge: Bool) {
        guard let pending else { return }
        do { try store.restore(pending, merge: merge); self.pending = nil; store.message = l("备份已导入", "Backup imported") }
        catch { self.error = error.localizedDescription }
    }
}
