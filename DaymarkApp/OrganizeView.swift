import SwiftUI
import DaymarkCore

struct OrganizeView: View {
    @Bindable var store: DayStore
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        SecondaryScreen(parent: "Daymark") {
            Button(l("完成", "Done")) { dismiss() }.accessibilityIdentifier("organize-done")
        } content: {
            List {
                if store.snapshot.events.contains(where: \.pinned) { group(pinned: true, title: l("置顶", "Pinned")) }
                if store.snapshot.events.contains(where: { !$0.pinned }) { group(pinned: false, title: l("其他", "Other")) }
            }.listStyle(.plain).contentMargins(.horizontal, DayDesign.spacing, for: .scrollContent).scrollContentBackground(.hidden)
                .overlay { if store.snapshot.events.isEmpty { DayEmptyState(title: l("还没有需要整理的日子", "Nothing to organize yet"), message: l("添加日子后，可在这里长按排序或置顶。", "Add a day, then drag to reorder or pin it here.")).allowsHitTesting(false) } }
                .environment(\.editMode, .constant(.active)).animation(DayDesign.motion, value: store.snapshot.events)
        }
    }
    private func group(pinned: Bool, title: String) -> some View {
        let events = store.snapshot.events.filter { $0.pinned == pinned }
        return Section(title) {
            ForEach(events) { event in
                HStack(spacing: 10) {
                    Text(event.name).dayText(.body).lineLimit(1)
                    if let value = try? DayCounter.value(for: event) {
                        Text("· " + (value.state == .today ? l("就是今天", "Today") : value.days + l(" 天", " d"))).dayText(.secondary).fontWeight(value.state == .today ? .bold : .regular).foregroundStyle(Color(hex: event.appearance.resolvedForeground)).lineLimit(1).fixedSize().layoutPriority(1)
                    }
                    Spacer(minLength: 4)
                    Button { store.perform(feedback: .selection) { try store.togglePin(event) } } label: {
                        Image(systemName: pinned ? "pin.fill" : "pin").foregroundStyle(DayDesign.accent).frame(width: 44, height: 44)
                    }.buttonStyle(.borderless).accessibilityLabel(pinned ? l("取消置顶", "Unpin") : l("置顶", "Pin"))
                }.padding(.vertical, 8).frame(minHeight: DayDesign.rowHeight)
                    .listRowInsets(EdgeInsets(top: 0, leading: 18, bottom: 0, trailing: 18))
                    .listRowSeparatorTint(DayDesign.separator).listRowBackground(pinned ? DayDesign.pinned : DayDesign.canvas)
            }.onMove { from, to in
                var ids = events.map(\.id); ids.move(fromOffsets: from, toOffset: to)
                guard ids != events.map(\.id) else { return }
                store.perform(feedback: .selection) { try store.reorder(ids, pinned: pinned) }
            }
        }
    }
}
