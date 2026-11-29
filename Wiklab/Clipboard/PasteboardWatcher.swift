import AppKit

@MainActor
final class PasteboardWatcher {
    private var lastChangeCount = NSPasteboard.general.changeCount
    private var timer: Timer?
    private var unreadableTicks = 0
    var onChange: ((Int) -> Void)?             // tells FinderCutState the count moved
    var onCapture: ((CapturedClip) -> Void)?   // HistoryStore.add
    var onUnreadable: ((Bool) -> Void)?        // clipboard changes but reads come back empty (§8.5)

    func start() {
        timer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
        timer?.tolerance = 0.1   // lets macOS coalesce wakeups
    }
    func stop() { timer?.invalidate(); timer = nil }

    private func tick() {
        let pb = NSPasteboard.general
        guard pb.changeCount != lastChangeCount else { return }
        lastChangeCount = pb.changeCount
        onChange?(pb.changeCount)
        let front = NSWorkspace.shared.frontmostApplication
        let types = pb.types?.map(\.rawValue) ?? []
        guard !ClipFilter.shouldSkip(types: types, sourceBundleID: front?.bundleIdentifier,
                                     ignoredBundleIDs: Preferences.ignoredBundleIDs,
                                     isPaused: Preferences.isPaused) else { return }
        switch PasteboardReader.capture(pb, source: front) {
        case .ready(let clip):
            readable()
            onCapture?(clip)
        case .pending(let finish):
            readable()
            // Image conversion + hashing off the main thread: the Finder key tap shares the main run loop.
            Task.detached(priority: .userInitiated) {
                guard let clip = finish() else { return }
                await MainActor.run { [weak self] in self?.onCapture?(clip) }
            }
        case nil where types.isEmpty:
            unreadableTicks += 1
            if unreadableTicks >= 3 { onUnreadable?(true) }
        case nil:
            break
        }
    }

    private func readable() {
        unreadableTicks = 0
        onUnreadable?(false)
    }
}
