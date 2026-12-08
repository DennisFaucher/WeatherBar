import SwiftUI

@main
struct WeatherBarApp: App {
    @StateObject private var store = WeatherStore()

    var body: some Scene {
        MenuBarExtra {
            ContentView()
                .environmentObject(store)
        } label: {
            HStack(spacing: 4) {
                Image(systemName: store.menuBarSymbol)
                Text(store.menuBarTitle)
            }
        }
        .menuBarExtraStyle(.window)
    }
}
