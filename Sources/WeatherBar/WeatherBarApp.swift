import SwiftUI

@main
struct WeatherBarApp: App {
    @StateObject private var store = WeatherStore()

    var body: some Scene {
        MenuBarExtra {
            ContentView()
                .environmentObject(store)
        } label: {
            Label(store.menuBarTitle, systemImage: store.menuBarSymbol)
        }
        .menuBarExtraStyle(.window)
    }
}
