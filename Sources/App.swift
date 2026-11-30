import SwiftUI

@main
struct ScannerQRApp: App {
    @StateObject private var history = HistoryStore()
    @StateObject private var preferences = ThemePreferences()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(history)
                .environmentObject(preferences)
                .preferredColorScheme(.dark)
        }
    }
}
