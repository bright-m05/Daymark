import SwiftUI
import DaymarkCore

struct DayEditorView: View {
    @Bindable var store: DayStore
    let existing: DayRecord?
    @Environment(\.dismiss) private var dismiss
    @State private var name: String
    @State private var kind: DayKind
    @State private var selectedDate: Date
    @State private var precise: Bool
    @State private var annual: Bool
    @State private var error: String?

    init(store: DayStore, existing: DayRecord?) {
        self.store = store; self.existing = existing
        _name = State(initialValue: existing?.name ?? "")
        _kind = State(initialValue: existing?.kind ?? .record)
        _selectedDate = State(initialValue: (try? existing?.date.resolved(in: Calendar(identifier: .gregorian), time: existing?.time)) ?? Date())
        _precise = State(initialValue: existing?.time != nil)
        _annual = State(initialValue: existing?.annual ?? false)
    }
    private var draft: DayRecord {
        var civil = Calendar(identifier: .gregorian); civil.timeZone = .current
        return DayRecord(id: existing?.id ?? UUID(), name: name.trimmingCharacters(in: .whitespacesAndNewlines), kind: kind,
                         date: CivilDate(selectedDate, calendar: civil),
                         time: precise ? ClockTime(hour: civil.component(.hour, from: selectedDate), minute: civil.component(.minute, from: selectedDate)) : nil,
                         annual: kind == .countdown && annual, detailed: precise && (existing?.detailed ?? false))
    }
    var body: some View {
        NavigationStack {
            Form {
                Section {
                    var preview = draft
                    let _ = preview.name = name.isEmpty ? "日子名称" : name
                    CalendarBookView(day: preview).frame(width: 210, height: 210)
                        .frame(maxWidth: .infinity).padding(.vertical, 8)
                }.listRowBackground(Color.clear)
                Section {
                    Picker("类型", selection: $kind) {
                        Text("倒数日").tag(DayKind.countdown)
                        Text("记录日").tag(DayKind.record)
                    }.pickerStyle(.segmented)
                    TextField("日子名称", text: $name).textInputAutocapitalization(.never)
                        .accessibilityLabel("日子名称")
                    DatePicker("日期", selection: $selectedDate, displayedComponents: .date)
                    Toggle("精确到时分", isOn: $precise)
                    if precise { DatePicker("时间", selection: $selectedDate, displayedComponents: .hourAndMinute) }
                    Toggle("每年重复", isOn: $annual).disabled(kind == .record)
                }
                if let error { Section { Label(error, systemImage: "exclamationmark.circle").foregroundStyle(.red).font(.footnote) } }
            }
            .navigationTitle(existing == nil ? "添加日子" : "编辑日子").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(existing == nil ? "添加" : "保存") {
                        do { try store.save(draft); dismiss() } catch { self.error = error.localizedDescription }
                    }.disabled(!store.canSave)
                }
            }
            .onChange(of: kind) { _, value in if value == .record { annual = false } }
        }
    }
}
