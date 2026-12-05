import SwiftUI

/// Selection belongs in a system form; the consequential action gets a two-button Alert.
struct DataChoiceSheet: View {
    let title: String
    let first: String
    let second: String
    let explanation: String
    let apply: (Bool) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var useFirst = true
    @State private var confirming = false
    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker(l("处理方式", "Action"), selection: $useFirst) {
                        Text(first).tag(true)
                        Text(second).tag(false)
                    }.pickerStyle(.inline).labelsHidden()
                } footer: { Text(explanation) }
            }
            .navigationTitle(title).navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(l("取消", "Cancel")) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button(l("继续", "Continue")) { confirming = true } }
            }
            .alert(useFirst ? first : second, isPresented: $confirming) {
                Button(l("取消", "Cancel"), role: .cancel) {}
                Button(l("确认", "Confirm")) { apply(useFirst); dismiss() }
            } message: { Text(explanation) }
        }.presentationDetents([.medium, .large])
    }
}
