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
                        TimelineView(.periodic(from: .now, by: 60)) { context in
                            CalendarBookView(day: event, now: context.date, assetDirectory: store.assets, language: store.language)
                                .frame(width: 280, height: 280)
                                .onTapGesture { if event.time != nil { var copy = event; copy.detailed.toggle(); store.perform { try store.save(copy) } } }
                                .accessibilityHint(event.time != nil ? l("轻点切换天数与完整时间", "Tap to switch time format") : "")
                        }.padding(.top, 12)
                        if !event.note.isEmpty { Text(event.note).font(.system(size: 16)).foregroundStyle(.secondary).frame(maxWidth: .infinity, alignment: .leading).textSelection(.enabled) }
                        PaperGroup {
                            Button { store.perform { try store.setDefault(id); store.message = l("已设为默认小组件日子", "Default widget day updated") } } label: {
                                SettingsRow(title: l("默认小组件", "Default widget")) { Image(systemName: store.snapshot.defaultDayID == id ? "checkmark.circle.fill" : "circle").foregroundStyle(DayDesign.accent) }
                            }.buttonStyle(.plain)
                            if event.kind == .record {
                                Hairline()
                                Button { path.append(.archive(id)) } label: {
                                    SettingsRow(title: l("创建子日历", "Create chapter")) { Image(systemName: "plus").foregroundStyle(DayDesign.accent) }
                                }.buttonStyle(.plain).accessibilityIdentifier("create-chapter")
                            }
                        }
                        if !event.chapters.isEmpty {
                            VStack(alignment: .leading, spacing: 12) {
                                Text(l("子日历", "Chapters")).font(.system(size: 12)).foregroundStyle(.secondary)
                                PaperGroup {
                                    ForEach(Array(event.chapters.enumerated()), id: \.element.id) { index, chapter in
                                        if index > 0 { Hairline() }
                                        Button { path.append(.chapter(id, chapter.id)) } label: {
                                            HStack(spacing: 12) {
                                                Text(chapter.name).font(.system(size: 16)).foregroundStyle(.primary).lineLimit(2)
                                                Spacer(minLength: 4)
                                                Text(chapter.value.days + l(" 天", " d")).font(.system(size: 16)).monospacedDigit().foregroundStyle(.secondary)
                                                Image(systemName: "chevron.right").font(.system(size: 11)).foregroundStyle(.tertiary)
                                            }.frame(minHeight: 56).contentShape(Rectangle())
                                        }.buttonStyle(.plain)
                                    }
                                }
                            }
                        }
                    }.padding(.horizontal, 22).padding(.bottom, 24)
                } else { ContentUnavailableView(l("日子不存在", "Day not found"), systemImage: "calendar") }
            }
        }
    }
}
struct ChapterEditorView: View {
    @Bindable var store: DayStore
    let parentID: UUID
    let chapterID: UUID
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var start = Date()
    @State private var end = Date()
    @State private var loaded = false
    @State private var error: String?
    @State private var deleting = false
    private var parent: DayRecord? { store.snapshot.events.first { $0.id == parentID } }
    private var chapter: DayChapter? { parent?.chapters.first { $0.id == chapterID } }
    var body: some View {
        SecondaryScreen(parent: l("详情", "Details")) {
            Button(l("保存", "Save")) { save() }.accessibilityIdentifier("save-chapter")
        } content: {
            ScrollView {
                VStack(spacing: 22) {
                    PaperGroup {
                        TextField(l("子日历名称", "Chapter name"), text: $name).font(.system(size: 16)).frame(minHeight: 64)
                        Hairline()
                        DatePicker(l("开始", "Start"), selection: $start, displayedComponents: chapter?.precise == true ? [.date, .hourAndMinute] : [.date]).frame(minHeight: 64)
                        Hairline()
                        DatePicker(l("结束", "End"), selection: $end, in: start..., displayedComponents: chapter?.precise == true ? [.date, .hourAndMinute] : [.date]).frame(minHeight: 64)
                    }
                    if let error { Text(error).font(.footnote).foregroundStyle(.red) }
                    Button(l("删除子日历", "Delete chapter"), role: .destructive) { deleting = true }.padding()
                }.padding(22)
            }
        }.onAppear { if !loaded, let chapter { name = chapter.name; start = chapter.start; end = chapter.end; loaded = true } }
            .confirmationDialog(l("删除这个子日历？", "Delete this chapter?"), isPresented: $deleting, titleVisibility: .visible) {
                Button(l("删除", "Delete"), role: .destructive) {
                    guard var event = parent else { return }
                    event.chapters.removeAll { $0.id == chapterID }
                    do { try store.save(event); dismiss() } catch { self.error = error.localizedDescription }
                }
            }
    }
    private func save() {
        guard var event = parent, let index = event.chapters.firstIndex(where: { $0.id == chapterID }) else { return }
        do {
            var replacement = try DayChapter(name: name.trimmingCharacters(in: .whitespacesAndNewlines), start: start, end: end, precise: chapter?.precise ?? false)
            replacement.id = chapterID; event.chapters[index] = replacement
            try store.save(event); dismiss()
        } catch { self.error = error.localizedDescription }
    }
}
