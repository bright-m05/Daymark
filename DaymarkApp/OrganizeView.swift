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
                group(pinned: true, title: l("置顶", "Pinned"))
                group(pinned: false, title: l("其他", "Other"))
            }.listStyle(.insetGrouped).scrollContentBackground(.hidden)
                .environment(\.editMode, .constant(.active)).animation(DayDesign.motion, value: store.snapshot.events)
        }
    }
    private func group(pinned: Bool, title: String) -> some View {
        let events = store.snapshot.events.filter { $0.pinned == pinned }
        return Section(title) {
            ForEach(events) { event in
                HStack(spacing: 10) {
                    Text(event.name).font(.system(size: 16)).lineLimit(1)
                    if let value = try? DayCounter.value(for: event) {
                        Text("· " + (value.state == .today ? l("就是今天", "Today") : value.days + l(" 天", " d"))).font(.system(size: 14)).foregroundStyle(.secondary).lineLimit(1)
                    }
                    Spacer(minLength: 4)
                    Button { store.perform { try store.togglePin(event) } } label: {
                        Image(systemName: pinned ? "pin.fill" : "pin").foregroundStyle(DayDesign.accent).frame(width: 40, height: 44)
                    }.buttonStyle(.borderless).accessibilityLabel(pinned ? l("取消置顶", "Unpin") : l("置顶", "Pin"))
                }.padding(.vertical, 4).listRowBackground(pinned ? DayDesign.accent.opacity(0.055) : DayDesign.paper)
            }.onMove { from, to in
                var ids = events.map(\.id); ids.move(fromOffsets: from, toOffset: to)
                store.perform { try store.reorder(ids, pinned: pinned) }
            }
        }
    }
}
