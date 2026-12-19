import AppKit
import KeyboardShortcuts
import Observation
import SwiftData

@MainActor @Observable
final class AppState {
    let container: ModelContainer
    let store: HistoryStore
    let watcher = PasteboardWatcher()
    var finderCut = FinderCutState()
    let panelController: HistoryPanelController
    var keyTap: KeyTap?          // nil until trusted + enabled
    let cutHUD = CutHUD()
    let onboarding = OnboardingController()
    let settings = SettingsController()
    var isTrusted = Permissions.isTrusted
    var clipboardUnreadable = false
    @ObservationIgnored private var permissionTimer: Timer?

    init() {
        FontLoader.registerAll()
        Preferences.registerDefaults()
        ThemeStore.shared.start()
        container = Self.makeContainer()
        store = HistoryStore(context: container.mainContext)
        panelController = HistoryPanelController(store: store)
        // onChange updates finderCut BEFORE onCapture reads isCutPending, so the cut clip gets its badge.
        watcher.onChange = { [weak self] count in self?.pasteboardChanged(count) }
        watcher.onCapture = { [weak self] clip in
            guard let self else { return }
            store.add(clip, isCut: finderCut.isCutPending)
        }
        watcher.onUnreadable = { [weak self] bad in
            if self?.clipboardUnreadable != bad { self?.clipboardUnreadable = bad }
        }
        watcher.start()
        KeyboardShortcuts.onKeyUp(for: .showHistory) { [weak self] in self?.panelController.toggle() }
        NotificationCenter.default.addObserver(forName: UserDefaults.didChangeNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.store.trim()   // a lower "Keep history" takes effect right away
                self?.refreshKeyTap()
            }
        }
        refreshKeyTap()
        if !isTrusted && !Preferences.hasSeenOnboarding { onboarding.show() }
    }

    /// History lives in Application Support/Wiklab (not the shared default.store), excluded from backups:
    /// it can hold secrets that weren't marked concealed.
    private static func makeContainer() -> ModelContainer {
        var dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Wiklab", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try? dir.setResourceValues(values)
        let config = ModelConfiguration(url: dir.appendingPathComponent("History.store"))
        return try! ModelContainer(for: ClipItem.self, configurations: config)   // crash early if the store is broken
    }

    private func pasteboardChanged(_ count: Int) {
        let before = finderCut.phase
        finderCut.pasteboardChanged(to: count, now: .now)
        if case .armed = before, case .cut = finderCut.phase {
            let urls = NSPasteboard.general.readObjects(forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true]) as? [URL] ?? []
            if !urls.isEmpty { cutHUD.show(fileURLs: urls) }
        } else if before != .idle, !finderCut.isCutPending {
            cutHUD.hide()
        }
    }

    /// Starts/stops the key tap and the permission poll to match trust + the setting.
    func refreshKeyTap() {
        let trusted = Permissions.isTrusted
        if trusted != isTrusted { isTrusted = trusted }
        if trusted && Preferences.finderCutEnabled {
            if keyTap == nil {
                let tap = KeyTap(appState: self)
                if tap.start() { keyTap = tap }
            }
        } else if let tap = keyTap {
            tap.stop(); keyTap = nil
        }
        if trusted { onboarding.close() }
        // Keep polling until trusted AND (if the feature is on) the tap is running: tapCreate can fail
        // even when trusted (e.g. right after the grant), and must be retried rather than given up.
        let done = trusted && (keyTap != nil || !Preferences.finderCutEnabled)
        if done {
            permissionTimer?.invalidate(); permissionTimer = nil
        } else if permissionTimer == nil {
            permissionTimer = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in
                MainActor.assumeIsolated { self?.refreshKeyTap() }
            }
        }
    }

    /// Shows the Settings window (menu, ⌘, and `wiklab` on the command line).
    func openSettings() { settings.show(state: self) }

    func confirmClearHistory() {
        let n = store.count
        guard n > 0 else { return }
        let alert = NSAlert()
        alert.messageText = "Delete all \(n) items?"
        alert.informativeText = "This can't be undone."
        alert.addButton(withTitle: "Delete")
        alert.addButton(withTitle: "Cancel")
        NSApp.activate(ignoringOtherApps: true)
        if alert.runModal() == .alertFirstButtonReturn { store.clearAll() }
    }
}
