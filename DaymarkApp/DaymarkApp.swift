import SwiftUI

@main
struct DaymarkApp: App {
    @State private var store = DayStore()
    var body: some Scene {
        WindowGroup {
            HomeView(store: store)
                .tint(Color(red: 0.23, green: 0.39, blue: 0.80))
        }
    }
}
