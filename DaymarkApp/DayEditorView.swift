import SwiftUI
import PhotosUI
import DaymarkCore

struct DayEditorView: View {
    @Bindable var store: DayStore
    let existing: DayRecord?
    var archive = false
    var parent: String? = nil
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize
    @ScaledMetric(relativeTo: .body) private var previewHeight: CGFloat = 128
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
    @AccessibilityFocusState private var dateTriggerFocused: Bool
    @AccessibilityFocusState private var timeTriggerFocused: Bool

    init(store: DayStore, existing: DayRecord?, archive: Bool = false, parent: String? = nil) {
        self.store = store; self.existing = existing; self.archive = archive; self.parent = parent
        let value = existing ?? DayRecord(name: "", kind: .countdown, date: CivilDate(Date(), calendar: Calendar(identifier: .gregorian)))
        _draft = State(initialValue: value)
        _selectedDate = State(initialValue: archive || existing == nil ? Date() : ((try? value.date.resolved(in: Calendar(identifier: .gregorian), time: value.time)) ?? Date()))
        _precise = State(initialValue: value.time != nil)
    }
    private var resolved: DayRecord {
        var value = draft
        var civil = Calendar(identifier: .gregorian); civil.timeZone = .current
        value.date = CivilDate(selectedDate, calendar: civil)
        value.time = precise ? ClockTime(hour: civil.component(.hour, from: selectedDate), minute: civil.component(.minute, from: selectedDate)) : nil
        value.annual = value.kind == .countdown && value.annual
        return value
    }
    private var preview: DayRecord { var value = resolved; if value.name.isEmpty { value.name = l("日子名称", "Day name") }; return value }
    var body: some View {
        SecondaryScreen(parent: parent ?? (existing == nil ? "Daymark" : l("详情", "Details")), backAttempt: baseline != nil && resolved != baseline ? { nameFocused = false; confirmingDiscard = true } : nil) {
            Button(existing == nil ? l("添加", "Add") : l("保存", "Save")) { save() }
                .fontWeight(.semibold).disabled(!store.canSave).accessibilityIdentifier("save-day")
        } content: {
            ScrollView {
                VStack(spacing: 16) {
                    Button {
                        if precise { draft.detailed = !resolved.detailed }
                    } label: {
                        // The fixed-size surface alone owns the tap. Rendered card
                        // descendants cannot intercept controls below the preview.
                        Color.clear
                            .frame(height: max(156, previewHeight))
                            .overlay {
                                CalendarBookView(day: preview, assetDirectory: store.assets, language: store.language, density: .compact)
                                    .allowsHitTesting(false)
                            }
                            .clipped()
                            .contentShape(Rectangle())
                    }.buttonStyle(.plain).disabled(!precise)
                        .accessibilityIdentifier("toggle-precision")
                        .padding(.top, 8)
                    EditorModeTabs(selection: $editingStyle, first: l("信息", "Info"), second: l("样式", "Style"))
                    if editingStyle { styleForm } else { informationForm }
                    if let error { Text(error).dayText(.caption).foregroundStyle(.red).frame(maxWidth: .infinity, alignment: .leading) }
                }.padding(.horizontal, DayDesign.spacing).padding(.bottom, 20)
            }.scrollDismissesKeyboard(.interactively)
        }
        .modifier(UnsavedDraftProtection(store: store, hasChanges: baseline != nil && resolved != baseline))
        .onAppear { if baseline == nil { baseline = resolved } }
        .onChange(of: precise) { _, enabled in
            guard enabled else { return }
            let calendar = Calendar(identifier: .gregorian)
            let now = Date()
            // Keep the chosen day; turning precision on starts at the current clock time.
            if let date = calendar.date(bySettingHour: calendar.component(.hour, from: now),
                                        minute: calendar.component(.minute, from: now), second: 0,
                                        of: selectedDate) {
                selectedDate = date
            }
        }
        .alert(l("放弃未保存的修改？", "Discard unsaved changes?"), isPresented: $confirmingDiscard) {
            Button(l("放弃修改", "Discard changes"), role: .destructive) { dismiss() }
            // A native two-action Alert uses a horizontal button row at standard text size.
            Button(l("继续编辑", "Keep editing"), role: .cancel) {}
        }
        .sheet(isPresented: $choosingDate, onDismiss: { dateTriggerFocused = true }) { dateSheet(timeOnly: false) }
        .sheet(isPresented: $choosingTime, onDismiss: { timeTriggerFocused = true }) { dateSheet(timeOnly: true) }
        .onChange(of: photo) { _, item in
            Task {
                do { if let data = try await item?.loadTransferable(type: Data.self) { draft.appearance.photo = try store.storePhoto(data) } }
                catch { self.error = error.localizedDescription }
            }
        }
    }
    private var fieldLayout: AnyLayout { typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12)) : AnyLayout(HStackLayout(spacing: 16)) }
    private var informationForm: some View {
        PaperGroup {
            HStack(spacing: 12) {
                Text(l("类型", "Type")).dayText(.caption).foregroundStyle(.secondary)
                Spacer()
                kindButton(.countdown, l("倒数日", "Countdown"))
                verticalLine
                kindButton(.record, l("记录日", "Record"))
            }.frame(minHeight: 64)
            Hairline()
            VStack(alignment: .leading, spacing: 8) {
                Text(l("名称", "Name")).dayText(.caption).foregroundStyle(.secondary)
                HStack {
                    TextField(l("日子名称", "Day name"), text: $draft.name).dayText(.body).focused($nameFocused)
                        .textInputAutocapitalization(.never).submitLabel(.done).onSubmit { nameFocused = false }.accessibilityIdentifier("day-name")
                        .onChange(of: draft.name) { _, value in if !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { nameInvalid = false } }
                        .accessibilityHint(nameInvalid ? l("请输入日子名称", "Enter a day name") : "")
                    if nameInvalid { Image(systemName: "exclamationmark.circle.fill").foregroundStyle(Color.red.opacity(0.65)).accessibilityLabel(l("请输入名称", "Name is required")) }
                }
            }.padding(.vertical, 12).frame(minHeight: 72)
            Rectangle().fill(nameInvalid ? Color.red.opacity(0.45) : nameFocused ? DayDesign.accent : DayDesign.separator).frame(height: nameFocused ? 1 : 0.5)
            if nameInvalid {
                Text(l("请输入日子名称", "Enter a day name")).dayText(.caption).foregroundStyle(.red)
                    .frame(maxWidth: .infinity, alignment: .leading).padding(.top, 8).accessibilityIdentifier("day-name-error")
            }
            fieldLayout {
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
                if !typeSize.isAccessibilitySize { verticalLine }
                VStack(alignment: .leading, spacing: 9) {
                    caption(l("日期", "Date"))
                    Button { nameFocused = false; choosingDate = true } label: {
                        Text(dateLabel).dayText(.body).lineLimit(1).minimumScaleFactor(0.6).foregroundStyle(.primary).frame(maxWidth: .infinity, alignment: .leading)
                    }.accessibilityIdentifier("date-select").accessibilityFocused($dateTriggerFocused)
                }.frame(maxWidth: .infinity)
            }.frame(minHeight: 80).padding(.vertical, typeSize.isAccessibilitySize ? 12 : 0)
            Hairline()
            fieldLayout {
                Toggle(isOn: $precise) { caption(l("精确到时分", "Exact time")) }.tint(DayDesign.accent).accessibilityIdentifier("precise-time")
                if !typeSize.isAccessibilitySize { verticalLine }
                Toggle(isOn: $draft.annual) { caption(l("每年重复", "Every year")) }.tint(DayDesign.accent).disabled(draft.kind == .record)
            }.frame(minHeight: 64).padding(.vertical, typeSize.isAccessibilitySize ? 12 : 0)
            if precise {
                Hairline()
                Button { nameFocused = false; choosingTime = true } label: {
                    SettingsRow(title: l("时间", "Time")) { Text(selectedDate, format: .dateTime.hour().minute()).foregroundStyle(.secondary) }
                }.buttonStyle(.plain).accessibilityIdentifier("time-select").accessibilityFocused($timeTriggerFocused)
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
            ThemeChoices(day: preview, assetDirectory: store.assets, language: store.language, selected: $draft.appearance.theme)
            Text(themeDescription).dayText(.caption).foregroundStyle(.secondary).frame(maxWidth: .infinity, alignment: .leading)
            PaperGroup {
                if draft.appearance.theme == .solid {
                    HStack {
                        ForEach(["F1E7D3", "E4EDF8", "E9EFE8", "F5E4E3", "283E34"], id: \.self) { color in
                            Button { guard draft.appearance.background != color else { return }; DayHaptics.play(.selection); draft.appearance.background = color; draft.appearance.foreground = color == "283E34" ? "F4F4E9" : "365E99" } label: {
                                Circle().fill(Color(hex: color)).frame(width: 28, height: 28).overlay { Circle().strokeBorder(draft.appearance.background == color ? DayDesign.accent : Color.primary.opacity(0.12), lineWidth: 2) }.frame(maxWidth: .infinity, minHeight: 44)
                            }.buttonStyle(.plain).accessibilityLabel(color)
                        }
                    }.padding(.vertical, 16)
                    Hairline()
                    ColorPicker(l("背景颜色", "Background"), selection: colorBinding(\.background), supportsOpacity: false).frame(minHeight: 64).dayText(.body)
                    Hairline()
                }
                if draft.appearance.theme == .custom {
                    PhotosPicker(selection: $photo, matching: .images) {
                        HStack { Text(l("从相册选择", "Choose photo")); Spacer(); Image(systemName: "photo").foregroundStyle(DayDesign.accent) }.frame(minHeight: 64)
                    }.dayText(.body).buttonStyle(.plain)
                    if draft.appearance.photo != nil {
                        Hairline()
                        Button(l("移除背景图片", "Remove photo")) { draft.appearance.photo = nil }.frame(maxWidth: .infinity, minHeight: 60)
                    }
                    Hairline()
                    ColorPicker(l("背景颜色", "Background"), selection: colorBinding(\.background), supportsOpacity: false).frame(minHeight: 64).dayText(.body)
                    Hairline()
                }
                ColorPicker(l("文字颜色", "Text color"), selection: foregroundBinding, supportsOpacity: false)
                    .frame(minHeight: 64).dayText(.body).accessibilityIdentifier("text-color")
            }
        }
    }
    private var foregroundBinding: Binding<Color> {
        Binding(get: { Color(hex: draft.appearance.resolvedForeground) },
                set: { draft.appearance.foregroundOverride = $0.rgbHex })
    }
    private func colorBinding(_ key: WritableKeyPath<DayAppearance, String>) -> Binding<Color> {
        Binding(get: { Color(hex: draft.appearance[keyPath: key]) }, set: { draft.appearance[keyPath: key] = $0.rgbHex })
    }
    private var themeDescription: String {
        switch draft.appearance.theme { case .classic: l("红色页头 · 暖白纸页", "Red header · warm paper"); case .retro: l("胡桃木纹 · 暖白纸页", "Wood grain · warm paper"); case .minimal: l("蓝白网格 · 简约日历", "Blue grid · simple calendar"); case .solid: l("纯色背景", "Solid background"); case .custom: l("你的照片 · 你的日子", "Your photo · your day") }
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

/// Both modes retain the same preview and draft; the selected underline is structural.
struct EditorModeTabs: View {
    @Binding var selection: Bool
    let first: String
    let second: String
    var body: some View {
        HStack(spacing: 32) {
            tab(first, value: false)
            tab(second, value: true)
            Spacer(minLength: 0)
        }.overlay(alignment: .bottom) { Hairline() }
    }
    private func tab(_ title: String, value: Bool) -> some View {
        Button { selection = value } label: {
            Text(title).dayText(.secondary).foregroundStyle(selection == value ? Color.primary : Color.secondary)
                .frame(minWidth: 44, minHeight: 44)
                .overlay(alignment: .bottom) { if selection == value { Rectangle().fill(DayDesign.ink).frame(height: 2) } }
        }.buttonStyle(.plain).accessibilityIdentifier(value ? "edit-style" : "edit-info")
            .accessibilityAddTraits(selection == value ? [.isSelected] : [])
    }
}

struct ThemeChoices: View {
    let day: DayRecord
    let assetDirectory: URL?
    let language: AppLanguage
    @Binding var selected: CalendarTheme
    @Environment(\.dynamicTypeSize) private var typeSize
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(l("日历样式", "Calendar style")).dayText(.caption).foregroundStyle(.secondary)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: typeSize.isAccessibilitySize ? 2 : 5), spacing: 12) {
                ForEach(CalendarTheme.allCases, id: \.self) { theme in
                    Button { guard selected != theme else { return }; selected = theme; DayHaptics.play(.selection) } label: {
                        VStack(spacing: 8) {
                            GeometryReader { proxy in
                                CalendarBookView(day: sample(theme), assetDirectory: assetDirectory, language: language, density: .widget)
                                    .frame(width: 170, height: 170)
                                    .scaleEffect(proxy.size.width / 170, anchor: .topLeading)
                                    .accessibilityHidden(true)
                            }.aspectRatio(1, contentMode: .fit)
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                                .padding(3)
                                .overlay { RoundedRectangle(cornerRadius: 10).stroke(selected == theme ? DayDesign.accent : Color.clear, lineWidth: 1) }
                            Text(name(theme)).dayText(.caption).lineLimit(typeSize.isAccessibilitySize ? nil : 1).minimumScaleFactor(0.7)
                                .foregroundStyle(selected == theme ? DayDesign.accent : Color.secondary)
                        }.padding(.horizontal, 1).padding(.top, 3).contentShape(Rectangle())
                    }.buttonStyle(.plain).accessibilityIdentifier("theme-" + theme.rawValue)
                        .accessibilityLabel(name(theme)).accessibilityAddTraits(selected == theme ? [.isSelected] : [])
                }
            }
        }
    }
    private func sample(_ theme: CalendarTheme) -> DayRecord {
        var result = day; result.appearance.theme = theme; return result
    }
    private func name(_ theme: CalendarTheme) -> String {
        switch theme { case .classic: l("经典", "Classic"); case .retro: l("复古", "Wood"); case .minimal: l("简约", "Minimal"); case .solid: l("纯色", "Solid"); case .custom: l("自定义", "Custom") }
    }
}
