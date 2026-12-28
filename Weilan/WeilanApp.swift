import SwiftUI
import SwiftData

@main
struct WeilanApp: App {
    var body: some Scene {
        WindowGroup {
            RootTabView()
        }
        .modelContainer(for: [Attack.self, AttackEntry.self, WeatherSnapshot.self])
    }
}

