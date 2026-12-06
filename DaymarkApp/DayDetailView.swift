import SwiftUI
import DaymarkCore

struct DayDetailView: View {
    @Bindable var store: DayStore
    let id: UUID
    @Binding var path: [DayRoute]
    private var event: DayRecord? { store.snapshot.events.first { $0.id == id } }
    var body: some View {
        SecondaryScreen(parent: "Daymark") {
            Button(l("编辑", "Edit")) { path.append(.edit(id)) }.disabled(event == nil).accessibilityIdentifier("edit-day")
        } content: {
            ScrollView {
                if let event {
                    VStack(spacing: 24) {
                        DetailCalendarCard(store: store, event: event).padding(.top, 12)
                        DayHistoryGrid(day: event).padding(.horizontal, 16)
                        if !event.note.isEmpty { Text(event.note).dayText(.body).foregroundStyle(.secondary).frame(maxWidth: .infinity, alignment: .leading).textSelection(.enabled) }
                        if event.kind == .record || !event.chapters.isEmpty {
                            VStack(alignment: .leading, spacing: 12) {
                                HStack {
                                    Text(l("子日历", "Chapters")).dayText(.caption).foregroundStyle(.secondary)
                                    Spacer()
                                    if event.kind == .record && !event.chapters.isEmpty {
                                        Button { path.append(.archive(id)) } label: {
                                            Image(systemName: "plus").frame(width: 44, height: 44)
                                        }.buttonStyle(.plain).foregroundStyle(DayDesign.accent)
                                            .accessibilityLabel(l("创建子日历", "Create chapter")).accessibilityIdentifier("create-chapter")
                                    }
                                }
                                if event.chapters.isEmpty {
                                    PaperGroup {
                                        Button { path.append(.archive(id)) } label: {
                                            SettingsRow(title: l("创建子日历", "Create chapter")) {
                                                Image(systemName: "plus").foregroundStyle(DayDesign.accent)
                                            }
                                        }.buttonStyle(.plain).accessibilityIdentifier("create-chapter")
                                    }
                                    VStack(spacing: 12) {
                                        Image(systemName: "calendar.badge.plus").font(.system(size: 24, weight: .regular))
                                        Text(l("点击上方，创建第一个子日历", "Tap above to create your first chapter")).dayText(.secondary)
                                    }.foregroundStyle(.secondary).frame(maxWidth: .infinity).padding(.vertical, 28)
                                } else {
                                    PaperGroup {
                                        ForEach(Array(event.chapters.enumerated()), id: \.element.id) { index, chapter in
                                            if index > 0 { Hairline() }
                                            Button { path.append(.editChapter(id, chapter.id)) } label: {
                                                HStack(spacing: 12) {
                                                    Text(chapter.name).dayText(.body).foregroundStyle(.primary).lineLimit(1).truncationMode(.tail)
                                                    Spacer(minLength: 4)
                                                    Text(chapter.value.days + l(" 天", " d")).dayText(.body).monospacedDigit().foregroundStyle(DayDesign.listCount).fixedSize().layoutPriority(1)
                                                    RowChevron()
                                                }.frame(minHeight: 56).contentShape(Rectangle())
                                            }.buttonStyle(.plain)
                                        }
                                    }
                                }
                            }
                        }
                    }.padding(.horizontal, DayDesign.spacing).padding(.bottom, 24)
                } else { ContentUnavailableView(l("日子不存在", "Day not found"), systemImage: "calendar") }
            }
        }
    }
}
/// Display toggles stay local instead of saving/reloading the whole library on every tap.
private struct DetailCalendarCard: View {
    @Bindable var store: DayStore
    let event: DayRecord
    @State private var detailed: Bool
    init(store: DayStore, event: DayRecord) {
        self.store = store; self.event = event
        _detailed = State(initialValue: event.detailed)
    }
    var body: some View {
        TimelineView(.periodic(from: .daymarkMinute, by: 60)) { context in
            CalendarBookButton(height: 184, enabled: event.time != nil, action: {
                guard event.time != nil else { return }
                detailed.toggle()
                DayHaptics.play(.selection)
            }) {
                CalendarBookView(day: event, now: context.date, assetDirectory: store.assets,
                                 language: store.language, detailedOverride: detailed, animateTimeChanges: true)
            }
        }
        .onChange(of: event.detailed) { _, value in detailed = value }
        .onDisappear {
            guard var latest = store.snapshot.events.first(where: { $0.id == event.id }),
                  latest.time != nil, latest.detailed != detailed else { return }
            latest.detailed = detailed
            store.perform { try store.save(latest) }
        }
    }
}

struct ChapterEditorView: View {
    @Bindable var store: DayStore
    let parentID: UUID
    let chapterID: UUID
    var onDeleted: (() -> Void)? = nil
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var start = Date()
    @State private var end = Date()
    @State private var loaded = false
    @State private var error: String?
    @State private var deleting = false
    @State private var confirmingDiscard = false
    private var hasChanges: Bool {
        guard loaded, let chapter else { return false }
        return name != chapter.name || start != chapter.start || end != chapter.end
    }
    private var parent: DayRecord? { store.snapshot.events.first { $0.id == parentID } }
    private var chapter: DayChapter? { parent?.chapters.first { $0.id == chapterID } }
    var body: some View {
        SecondaryScreen(parent: l("详情", "Details"), backAttempt: hasChanges ? { confirmingDiscard = true } : nil) {
            Button(l("保存", "Save")) { save() }.accessibilityIdentifier("save-chapter")
        } content: {
            ScrollView {
                VStack(spacing: 22) {
                    if let parent, let chapter {
                        let calendar = savedCalendar(chapter)
                        let preview = previewDay(parent, chapter, calendar)
                        CalendarBookView(day: preview, now: end, assetDirectory: store.assets, language: store.language, density: .compact, endDate: end, frozenValue: (try? chapter.edited(name: name, start: start, end: end))?.value ?? chapter.value, calendar: calendar)
                            .frame(height: 156)
                    }
                    PaperGroup {
                        TextField(l("子日历名称", "Chapter name"), text: $name).dayText(.body).frame(minHeight: 64)
                        Hairline()
                        DatePicker(l("开始", "Start"), selection: $start, displayedComponents: chapter?.precise == true ? [.date, .hourAndMinute] : [.date]).frame(minHeight: 64)
                            .environment(\.timeZone, chapter?.timeZoneID.flatMap(TimeZone.init(identifier:)) ?? .current)
                        Hairline()
                        DatePicker(l("结束", "End"), selection: $end, in: start..., displayedComponents: chapter?.precise == true ? [.date, .hourAndMinute] : [.date]).frame(minHeight: 64)
                            .environment(\.timeZone, chapter?.timeZoneID.flatMap(TimeZone.init(identifier:)) ?? .current)
                    }
                    if let error { Text(error).font(.footnote).foregroundStyle(.red) }
                    Button(l("删除子日历", "Delete chapter"), role: .destructive) { deleting = true }.padding()
                }.padding(DayDesign.spacing)
            }
        }.modifier(UnsavedDraftProtection(store: store, hasChanges: hasChanges))
            .onAppear { if !loaded, let chapter { name = chapter.name; start = chapter.start; end = chapter.end; loaded = true } }
            .alert(l("放弃未保存的修改？", "Discard unsaved changes?"), isPresented: $confirmingDiscard) {
                Button(l("放弃修改", "Discard changes"), role: .destructive) { dismiss() }
                // A native two-action Alert uses a horizontal button row at standard text size.
            Button(l("继续编辑", "Keep editing"), role: .cancel) {}
            }
            .alert(l("删除这个子日历？", "Delete this chapter?"), isPresented: $deleting) {
                Button(l("取消", "Cancel"), role: .cancel) {}
                Button(l("删除", "Delete"), role: .destructive) {
                    guard var event = parent else { return }
                    event.chapters.removeAll { $0.id == chapterID }
                    do { try store.save(event); DayHaptics.play(.success); if let onDeleted { onDeleted() } else { dismiss() } } catch { self.error = error.localizedDescription; DayHaptics.play(.error) }
                }
            }
    }
    private func savedCalendar(_ chapter: DayChapter) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = chapter.timeZoneID.flatMap(TimeZone.init(identifier:)) ?? .current
        return calendar
    }
    private func previewDay(_ parent: DayRecord, _ chapter: DayChapter, _ calendar: Calendar) -> DayRecord {
        var day = DayRecord(name: name.isEmpty ? chapter.name : name, kind: .record, date: CivilDate(start, calendar: calendar), time: chapter.precise ? ClockTime(hour: calendar.component(.hour, from: start), minute: calendar.component(.minute, from: start)) : nil, detailed: chapter.precise)
        day.appearance = parent.appearance
        return day
    }
    private func save() {
        guard var event = parent, let index = event.chapters.firstIndex(where: { $0.id == chapterID }) else { return }
        do {
            event.chapters[index] = try event.chapters[index].edited(name: name.trimmingCharacters(in: .whitespacesAndNewlines), start: start, end: end)
            try store.save(event); DayHaptics.play(.success); dismiss()
        } catch { self.error = error.localizedDescription; DayHaptics.play(.error) }
    }
}
