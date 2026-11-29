import SwiftUI

@main
struct WiklabApp: App {
    @State private var state = AppState()

    var body: some Scene {
        MenuBarExtra {
            MenuBarView().environment(state).wkWindowRoot()
        } label: {
            Image("MenuBarIcon")
        }
        .menuBarExtraStyle(.window)

        Settings {
            SettingsView().environment(state).wkWindowRoot()
        }
    }
}
