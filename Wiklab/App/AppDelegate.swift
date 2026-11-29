import AppKit

/// Owns `AppState` and handles `wiklab://` links (from the `wiklab` command line tool).
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let state = AppState()

    func application(_ application: NSApplication, open urls: [URL]) {
        // Any app or web page can open a wiklab:// link, so only known, harmless actions are handled.
        for url in urls where url.scheme == "wiklab" {
            switch url.host {
            case "settings", nil: state.openSettings()
            case "history": state.panelController.show()
            default: break
            }
        }
    }
}
