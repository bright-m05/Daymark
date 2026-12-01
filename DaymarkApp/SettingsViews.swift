import SwiftUI
import PhotosUI
import UniformTypeIdentifiers
import DaymarkCore

struct ProfileView: View {
    @Bindable var store: DayStore
    @State private var photo: PhotosPickerItem?
    @State private var editingName = false
    @State private var error: String?
    var body: some View {
        let avatarURL = store.imageURL(store.snapshot.preferences.avatar)
        ScrollView {
            VStack(spacing: 22) {
                PhotosPicker(selection: $photo, matching: .images) {
                    AvatarView(file: avatarURL, size: 78)
                        .overlay(alignment: .bottomTrailing) { Image(systemName: "camera.fill").font(.system(size: 10)).padding(6).background(DayDesign.paper, in: Circle()).foregroundStyle(DayDesign.accent) }
                }.buttonStyle(.plain).accessibilityLabel(l("修改头像", "Change avatar")).padding(.top, 38)
                Text(store.snapshot.preferences.name).font(.system(size: 18, weight: .regular)).padding(.top, -10)
                PaperGroup {
                    Button { editingName = true } label: {
                        SettingsRow(title: l("用户名", "Name")) { Text(store.snapshot.preferences.name).foregroundStyle(.secondary).lineLimit(1); Image(systemName: "chevron.right").font(.system(size: 10)).foregroundStyle(.tertiary) }
                    }.buttonStyle(.plain).accessibilityIdentifier("edit-profile-name")
                    Hairline()
                    SettingsRow(title: l("账号", "Account")) { Text(l("本机使用", "On this device")).foregroundStyle(.secondary) }
                    Hairline()
                    SettingsRow(title: l("日子", "Days")) { Text(String(store.snapshot.events.count)).foregroundStyle(.secondary) }
                }
                Text(l("资料和日子保存在这台设备。使用完整备份可迁移到其他设备。", "Your profile and days stay on this device. Use a full backup to move them to another device.")).font(.system(size: 12)).foregroundStyle(.secondary).frame(maxWidth: .infinity, alignment: .leading)
                if let error { Text(error).font(.footnote).foregroundStyle(.red) }
            }.padding(.horizontal, 22).padding(.bottom, 24)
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
    let save: (String) throws -> Void
    init(initialName: String, save: @escaping (String) throws -> Void) {
        _name = State(initialValue: initialName); self.save = save
    }
    private var trimmed: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text(l("修改用户名", "Edit name")).font(.system(size: 17))
                Spacer()
                Button(l("完成", "Done")) {
                    do { try save(trimmed) } catch { self.error = error.localizedDescription }
                }.frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
                    .disabled(trimmed.isEmpty || trimmed.count > 60).accessibilityIdentifier("save-profile-name")
            }
            TextField(l("用户名", "Name"), text: $name).font(.system(size: 16))
                .padding(.vertical, 12).overlay(alignment: .bottom) { Hairline() }.accessibilityIdentifier("profile-name")
            Text(error ?? l("最多 60 个字符", "Up to 60 characters")).font(.system(size: 12)).foregroundStyle(.secondary)
            Spacer()
        }.padding(24).presentationDetents([.height(260)]).presentationDragIndicator(.visible)
    }
}
struct LanguageView: View {
    @Bindable var store: DayStore
    private func translated(_ chinese: String, _ english: String) -> String {
        l(chinese, english, language: store.language)
    }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                PaperGroup {
                    Text(translated("选择语言", "Choose language")).font(.system(size: 12)).foregroundStyle(.secondary).frame(maxWidth: .infinity, alignment: .leading).padding(.vertical, 16)
                    ForEach(AppLanguage.allCases, id: \.self) { option in
                        Hairline()
                        Button {
                            store.perform { var p = store.snapshot.preferences; p.language = option; try store.preferences(p) }
                        } label: {
                            SettingsRow(title: option == .system ? translated("跟随系统", "System") : option == .zh ? "简体中文" : "English") {
                                Image(systemName: store.language == option ? "checkmark.circle.fill" : "circle").foregroundStyle(store.language == option ? DayDesign.accent : Color.secondary.opacity(0.25))
                            }
                        }.buttonStyle(.plain).accessibilityIdentifier("language-" + option.rawValue)
                    }
                }
                PaperGroup {
                    Text(translated("切换示例", "Preview")).font(.system(size: 12)).foregroundStyle(.secondary).frame(maxWidth: .infinity, alignment: .leading).padding(.vertical, 16)
                    Hairline()
                    SettingsRow(title: translated("下一次旅行", "Next adventure")) {
                        Text(translated("还有 28 天", "28 days until")).foregroundStyle(DayDesign.countdown)
                    }
                    Hairline()
                    SettingsRow(title: translated("开始跑步", "Started running")) {
                        Text(translated("已经 16 天", "16 days since")).foregroundStyle(DayDesign.record)
                    }
                }
            }.padding(22)
        }
    }
}
struct AboutView: View {
    @Bindable var store: DayStore
    @Binding var path: [DayRoute]
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Daymark").font(.system(size: 30, weight: .medium, design: .rounded))
                    Text("Days since. Days until.").font(.system(size: 14)).foregroundStyle(.secondary)
                }.padding(.top, 26).padding(.bottom, 8)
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
                        SettingsRow(title: l("管理员邮箱", "Contact")) { Text("example@example.com").foregroundStyle(.secondary).font(.system(size: 14)).lineLimit(1).minimumScaleFactor(0.7) }
                    }.buttonStyle(.plain)
                    Hairline()
                    SettingsRow(title: l("版本", "Version")) {
                        Text(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.2.0").foregroundStyle(.secondary)
                    }
                }
            }.padding(.horizontal, 22).padding(.bottom, 24)
        }
    }
    private var chevron: some View { Image(systemName: "chevron.right").font(.system(size: 11)).foregroundStyle(.tertiary) }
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
                VStack(alignment: .leading, spacing: 22) {
                    PaperGroup {
                        Text(l("完整备份", "Full backup")).font(.system(size: 12)).foregroundStyle(.secondary).padding(.vertical, 16).frame(maxWidth: .infinity, alignment: .leading)
                        Hairline()
                        Button {
                            do { document = BackupDocument(data: try store.backup()); exporting = true }
                            catch { self.error = error.localizedDescription }
                        } label: { SettingsRow(title: l("导出备份", "Export backup")) { Image(systemName: "square.and.arrow.up").foregroundStyle(DayDesign.accent) } }.buttonStyle(.plain).accessibilityIdentifier("export-backup")
                        Hairline()
                        Button { importing = true } label: { SettingsRow(title: l("导入备份", "Import backup")) { Image(systemName: "square.and.arrow.down").foregroundStyle(DayDesign.accent) } }.buttonStyle(.plain).accessibilityIdentifier("import-backup")
                    }
                    Text(l("包含全部日子、子日历、样式、照片和个人资料。导入时可替换本机数据，或将两份数据都保留。", "Includes all days, chapters, styles, photos and your profile. Import can replace this device's library or keep both libraries.")).font(.system(size: 12)).foregroundStyle(.secondary)
                    Text(l("当前为本地版本，不会自动上传数据。请将备份保存到你信任的位置。", "This local version does not upload your data. Save backups somewhere you trust.")).font(.system(size: 12)).foregroundStyle(.secondary)
                    if let error { Text(error).font(.footnote).foregroundStyle(.red) }
                }.padding(22)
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
