import SwiftUI
import PhotosUI
import DaymarkCore

struct DayEditorView: View {
    @Bindable var store: DayStore
    let existing: DayRecord?
    var archive = false
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var draft: DayRecord
    @State private var selectedDate: Date
    @State private var precise: Bool
    @State private var editingStyle = false
    @State private var nameInvalid = false
    @State private var error: String?
    @State private var baseline: DayRecord?
    @State private var confirmingDiscard = false
    @State private var choosingDate = false
    @State private var choosingTime = false
    @State private var photo: PhotosPickerItem?
    @State private var archiveTime = Date()
    @FocusState private var nameFocused: Bool

    init(store: DayStore, existing: DayRecord?, archive: Bool = false) {
        self.store = store; self.existing = existing; self.archive = archive
        let value = existing ?? DayRecord(name: "", kind: .countdown, date: CivilDate(Date(), calendar: Calendar(identifier: .gregorian)))
        _draft = State(initialValue: value)
        _selectedDate = State(initialValue: archive ? Date() : ((try? value.date.resolved(in: Calendar(identifier: .gregorian), time: value.time)) ?? Date()))
        _precise = State(initialValue: value.time != nil)
    }
    private var resolved: DayRecord {
        var value = draft
        var civil = Calendar(identifier: .gregorian); civil.timeZone = .current
        value.date = CivilDate(selectedDate, calendar: civil)
        value.time = precise ? ClockTime(hour: civil.component(.hour, from: selectedDate), minute: civil.component(.minute, from: selectedDate)) : nil
        value.annual = value.kind == .countdown && value.annual
        if !precise { value.detailed = false }
        return value
    }
    private var preview: DayRecord { var value = resolved; if value.name.isEmpty { value.name = l("日子名称", "Day name") }; return value }
    var body: some View {
        SecondaryScreen(parent: existing == nil ? "Daymark" : l("详情", "Details"), backAttempt: baseline != nil && resolved != baseline ? { nameFocused = false; confirmingDiscard = true } : nil) {
            Button(existing == nil ? l("添加", "Add") : l("保存", "Save")) { save() }
                .fontWeight(.semibold).disabled(!store.canSave).accessibilityIdentifier("save-day")
        } content: {
            GeometryReader { geometry in
                ScrollView {
                    VStack(spacing: 16) {
                        CalendarBookView(day: preview, assetDirectory: store.assets, language: store.language)
                            .frame(width: min(260, max(195, geometry.size.height * 0.34)), height: min(260, max(195, geometry.size.height * 0.34)))
                            .onTapGesture { if precise { draft.detailed.toggle() } }
                            .padding(.top, 8)
                        HStack {
                            Text(editingStyle ? themeDescription : " ").dayText(.caption).foregroundStyle(.secondary)
                            Spacer()
                            Button(editingStyle ? l("编辑信息", "Edit info") : l("编辑样式", "Edit style")) {
                                nameFocused = false
                                withAnimation(.easeInOut(duration: 0.2)) { editingStyle.toggle() }
                            }.dayText(.caption).accessibilityIdentifier("edit-style")
                        }
                        if editingStyle { styleForm } else { informationForm }
                        if let error { Text(error).dayText(.caption).foregroundStyle(.red).frame(maxWidth: .infinity, alignment: .leading) }
                    }.padding(.horizontal, DayDesign.spacing).padding(.bottom, 20)
                }.scrollDismissesKeyboard(.interactively)
            }
        }
        .onAppear { if baseline == nil { baseline = resolved } }
        .confirmationDialog(l("放弃未保存的修改？", "Discard unsaved changes?"), isPresented: $confirmingDiscard, titleVisibility: .visible) {
            Button(l("放弃修改", "Discard changes"), role: .destructive) { dismiss() }
            // Keep this explicit: popover presentations omit cancel-role buttons.
            Button(l("继续编辑", "Keep editing")) {}
        }
        .sheet(isPresented: $choosingDate) { dateSheet(timeOnly: false) }
        .sheet(isPresented: $choosingTime) { dateSheet(timeOnly: true) }
        .onChange(of: photo) { _, item in
            Task {
                do { if let data = try await item?.loadTransferable(type: Data.self) { draft.appearance.photo = try store.storePhoto(data) } }
                catch { self.error = error.localizedDescription }
            }
        }
    }
    private var informationForm: some View {
        PaperGroup {
            HStack(spacing: 12) {
                Text(l("类型", "Type")).dayText(.caption).foregroundStyle(.secondary)
                Spacer()
                kindButton(.countdown, l("倒数日", "Countdown"))
                verticalLine
                kindButton(.record, l("记录日", "Record"))
            }.frame(minHeight: 60)
            Hairline()
            VStack(alignment: .leading, spacing: 8) {
                Text(l("名称", "Name")).dayText(.caption).foregroundStyle(.secondary)
                HStack {
                    TextField(l("日子名称", "Day name"), text: $draft.name).dayText(.body).focused($nameFocused)
                        .textInputAutocapitalization(.never).submitLabel(.done).onSubmit { nameFocused = false }.accessibilityIdentifier("day-name")
                        .onChange(of: draft.name) { _, _ in nameInvalid = false }
                    if nameInvalid { Image(systemName: "exclamationmark.circle.fill").foregroundStyle(Color.red.opacity(0.65)).accessibilityLabel(l("请输入名称", "Name is required")) }
                }
            }.padding(.vertical, 12).frame(minHeight: 72)
            Rectangle().fill(nameInvalid ? Color.red.opacity(0.45) : DayDesign.separator).frame(height: 0.5)
            HStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 9) {
                    caption(l("历法", "Calendar"))
                    Menu {
                        Button(l("公历", "Gregorian")) { draft.calendarStyle = .solar }
                        Button(l("农历", "Lunar")) { draft.calendarStyle = .lunar }
                    } label: {
                        HStack { Text(draft.calendarStyle == .solar ? l("公历", "Gregorian") : l("农历", "Lunar")); Spacer(); Image(systemName: "chevron.down").font(.system(size: 10)) }
                            .dayText(.body).foregroundStyle(.primary).contentShape(Rectangle())
                    }.accessibilityIdentifier("calendar-select")
                }.frame(maxWidth: .infinity)
                verticalLine
                VStack(alignment: .leading, spacing: 9) {
                    caption(l("日期", "Date"))
                    Button { nameFocused = false; choosingDate = true } label: {
                        Text(dateLabel).dayText(.body).lineLimit(1).minimumScaleFactor(0.6).foregroundStyle(.primary).frame(maxWidth: .infinity, alignment: .leading)
                    }.accessibilityIdentifier("date-select")
                }.frame(maxWidth: .infinity)
            }.frame(minHeight: 78)
            Hairline()
            HStack(spacing: 16) {
                Toggle(isOn: $precise) { caption(l("精确到时分", "Exact time")) }.tint(DayDesign.accent)
                verticalLine
                Toggle(isOn: $draft.annual) { caption(l("每年重复", "Every year")) }.tint(DayDesign.accent).disabled(draft.kind == .record)
            }.frame(minHeight: 64)
            if precise {
                Hairline()
                Button { nameFocused = false; choosingTime = true } label: {
                    SettingsRow(title: l("时间", "Time")) { Text(selectedDate, format: .dateTime.hour().minute()).foregroundStyle(.secondary) }
                }.buttonStyle(.plain)
            }
            Hairline()
            VStack(alignment: .leading, spacing: 8) {
                caption(l("备注", "Note"))
                TextField(l("记下此刻的心情", "A few words about this day"), text: $draft.note, axis: .vertical)
                    .dayText(.body).lineLimit(1...3).accessibilityIdentifier("day-note")
            }.padding(.vertical, 12)
        }.onChange(of: draft.kind) { _, kind in if kind == .record { draft.annual = false } }
    }
    private func kindButton(_ kind: DayKind, _ title: String) -> some View {
        Button { guard draft.kind != kind else { return }; draft.kind = kind; DayHaptics.play(.selection) } label: {
            HStack(spacing: 6) {
                Image(systemName: draft.kind == kind ? "largecircle.fill.circle" : "circle").foregroundStyle(draft.kind == kind ? DayDesign.accent : Color.secondary.opacity(0.4))
                Text(title).foregroundStyle(.primary)
            }.dayText(.body).frame(minHeight: 44).contentShape(Rectangle())
        }.buttonStyle(.plain).disabled(archive).accessibilityIdentifier(kind == .record ? "kind-record" : "kind-countdown")
            .accessibilityValue(draft.kind == kind ? l("已选择", "Selected") : l("未选择", "Not selected"))
    }
    private var verticalLine: some View { Rectangle().fill(DayDesign.separator).frame(width: 0.5, height: 28).accessibilityHidden(true) }
    private func caption(_ title: String) -> some View { Text(title).dayText(.caption).foregroundStyle(.secondary) }
    private var dateLabel: String {
        if draft.calendarStyle == .lunar { return LunarCalendar.label(for: selectedDate, locale: Locale(identifier: store.language == .en ? "en" : "zh_CN")) }
        let d = CivilDate(selectedDate, calendar: Calendar(identifier: .gregorian))
        return l("\(d.year)年\(d.month)月\(d.day)日", "\(d.year)/\(d.month)/\(d.day)")
    }
    private func dateSheet(timeOnly: Bool) -> some View {
        DayDateSheet(initialDate: selectedDate, timeOnly: timeOnly,
                     lunar: draft.calendarStyle == .lunar, annual: draft.annual) { selectedDate = $0 }
    }

    private var styleForm: some View {
        VStack(spacing: 18) {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: typeSize.isAccessibilitySize ? 2 : 5), spacing: 8) {
                ForEach(CalendarTheme.allCases, id: \.self) { theme in
                    Button { guard draft.appearance.theme != theme else { return }; DayHaptics.play(.selection); withAnimation(.easeInOut(duration: 0.18)) { draft.appearance.theme = theme } } label: {
                        Text(themeName(theme)).dayText(.caption).lineLimit(typeSize.isAccessibilitySize ? nil : 1).minimumScaleFactor(0.75).frame(maxWidth: .infinity, minHeight: 44).padding(.vertical, typeSize.isAccessibilitySize ? 8 : 0)
                            .foregroundStyle(draft.appearance.theme == theme ? DayDesign.onAccent : Color.secondary)
                            .background(draft.appearance.theme == theme ? DayDesign.accent : DayDesign.paper, in: Capsule())
                    }.buttonStyle(.plain).accessibilityIdentifier("theme-" + theme.rawValue)
                }
            }
            if draft.appearance.theme == .solid {
                PaperGroup {
                    HStack {
                        ForEach(["F1E7D3", "E4EDF8", "E9EFE8", "F5E4E3", "283E34"], id: \.self) { color in
                            Button { guard draft.appearance.background != color else { return }; DayHaptics.play(.selection); draft.appearance.background = color; draft.appearance.foreground = color == "283E34" ? "F4F4E9" : "365E99" } label: {
                                Circle().fill(Color(hex: color)).frame(width: 32, height: 32).overlay { Circle().strokeBorder(draft.appearance.background == color ? DayDesign.accent : Color.primary.opacity(0.12), lineWidth: 2) }.frame(maxWidth: .infinity, minHeight: 44)
                            }.buttonStyle(.plain).accessibilityLabel(color)
                        }
                    }.padding(.vertical, 16)
                    Hairline()
                    ColorPicker(l("背景颜色", "Background"), selection: colorBinding(\.background), supportsOpacity: false).frame(minHeight: 60).dayText(.body)
                }
            }
            if draft.appearance.theme == .custom {
                PaperGroup {
                    PhotosPicker(selection: $photo, matching: .images) {
                        HStack { Text(l("从相册选择", "Choose photo")); Spacer(); Image(systemName: "photo").foregroundStyle(DayDesign.accent) }.frame(minHeight: 60)
                    }.dayText(.body).buttonStyle(.plain)
                    if draft.appearance.photo != nil {
                        Hairline()
                        Button(l("移除背景图片", "Remove photo")) { draft.appearance.photo = nil }.frame(maxWidth: .infinity, minHeight: 60)
                    }
                    Hairline()
                    ColorPicker(l("背景颜色", "Background"), selection: colorBinding(\.background), supportsOpacity: false).frame(minHeight: 60).dayText(.body)
                }
            }
            if draft.appearance.theme == .custom || draft.appearance.theme == .solid {
                PaperGroup { ColorPicker(l("文字颜色", "Text color"), selection: colorBinding(\.foreground), supportsOpacity: false).frame(minHeight: 60).dayText(.body) }
            }
        }
    }
    private func colorBinding(_ key: WritableKeyPath<DayAppearance, String>) -> Binding<Color> {
        Binding(get: { Color(hex: draft.appearance[keyPath: key]) }, set: { draft.appearance[keyPath: key] = $0.rgbHex })
    }
    private func themeName(_ theme: CalendarTheme) -> String {
        switch theme { case .classic: l("经典", "Classic"); case .retro: l("复古", "Wood"); case .minimal: l("简约", "Minimal"); case .solid: l("纯色", "Solid"); case .custom: l("自定义", "Custom") }
    }
    private var themeDescription: String {
        switch draft.appearance.theme { case .classic: l("米白纸页 · 经典装订", "Warm paper · classic binding"); case .retro: l("胡桃木纹 · 暖白纸页", "Wood grain · warm paper"); case .minimal: l("蓝白网格 · 简约日历", "Blue grid · simple calendar"); case .solid: l("纯色背景", "Solid background"); case .custom: l("你的照片 · 你的日子", "Your photo · your day") }
    }
    private func save() {
        guard !draft.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { nameInvalid = true; nameFocused = true; DayHaptics.play(.warning); return }
        do {
            var value = resolved; value.name = value.name.trimmingCharacters(in: .whitespacesAndNewlines)
            if archive, let existing {
                let calendar = Calendar(identifier: .gregorian)
                let earliest = precise ? Date(timeIntervalSince1970: floor(archiveTime.timeIntervalSince1970 / 60) * 60) : calendar.startOfDay(for: archiveTime)
                guard selectedDate >= earliest else { error = l("新的开始时间不能早于上一段结束时间", "The new start cannot precede the previous chapter's end"); return }
                value.chapters = try existing.archiving(at: archiveTime).chapters
            }
            try store.save(value)
            DayHaptics.play(.success)
            nameFocused = false
            store.message = existing == nil ? l("已添加日子", "Day added") : l("已保存", "Saved")
            dismiss()
        } catch { self.error = error.localizedDescription; DayHaptics.play(.error) }
    }
}
