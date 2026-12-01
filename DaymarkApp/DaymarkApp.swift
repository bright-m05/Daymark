import SwiftUI

@main
struct DaymarkApp: App {
    @State private var store = DayStore()
    var body: some Scene {
        WindowGroup {
            HomeView(store: store).tint(DayDesign.accent)
                .environment(\.locale, store.language == .system ? Locale.current : Locale(identifier: store.language == .zh ? "zh_CN" : "en"))
        }
    }
}
