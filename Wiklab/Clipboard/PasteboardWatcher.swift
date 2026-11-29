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
        if let clip = PasteboardReader.read(pb, source: front) {
            unreadableTicks = 0
            onUnreadable?(false)
            onCapture?(clip)
        } else if types.isEmpty {
            unreadableTicks += 1
            if unreadableTicks >= 3 { onUnreadable?(true) }
        }
    }
}
