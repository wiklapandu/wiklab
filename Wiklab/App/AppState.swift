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
    var isTrusted = Permissions.isTrusted
    var clipboardUnreadable = false
    @ObservationIgnored private var permissionTimer: Timer?

    init() {
        FontLoader.registerAll()
        Preferences.registerDefaults()
        container = try! ModelContainer(for: ClipItem.self)   // crash early if the store is broken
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
            MainActor.assumeIsolated { self?.refreshKeyTap() }
        }
        refreshKeyTap()
        if !isTrusted && !Preferences.hasSeenOnboarding { onboarding.show() }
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
        if trusted {
            permissionTimer?.invalidate(); permissionTimer = nil
            onboarding.close()
        } else if permissionTimer == nil {
            permissionTimer = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in
                MainActor.assumeIsolated { self?.refreshKeyTap() }
            }
        }
    }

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
