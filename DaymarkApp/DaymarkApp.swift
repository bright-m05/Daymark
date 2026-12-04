import SwiftUI

@main
struct DaymarkApp: App {
    @State private var store = DayStore()
    var body: some Scene {
        WindowGroup {
            Group {
                #if DEBUG
                if ProcessInfo.processInfo.arguments.contains("-design-acceptance") { DesignAcceptanceGallery() }
                else { HomeView(store: store) }
                #else
                HomeView(store: store)
                #endif
            }.tint(DayDesign.accent)
                .environment(\.locale, store.language == .system ? Locale.current : Locale(identifier: store.language == .zh ? "zh_CN" : "en"))
        }
    }
}
