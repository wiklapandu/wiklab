import AppKit

/// Rewrites ⌘X / ⌘V in Finder (see PLAN §7). Runs on the main run loop; the callback must stay fast.
final class KeyTap {
    private weak var appState: AppState?
    fileprivate var port: CFMachPort?
    private var source: CFRunLoopSource?

    init(appState: AppState) { self.appState = appState }

    /// false when the tap could not be created (no Accessibility permission).
    func start() -> Bool {
        let mask = CGEventMask(1 << CGEventType.keyDown.rawValue)
        guard let port = CGEvent.tapCreate(tap: .cgSessionEventTap, place: .headInsertEventTap, options: .defaultTap,
                                           eventsOfInterest: mask, callback: keyTapCallback,
                                           userInfo: Unmanaged.passUnretained(self).toOpaque()) else { return false }
        self.port = port
        source = CFMachPortCreateRunLoopSource(nil, port, 0)
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        CGEvent.tapEnable(tap: port, enable: true)
        return true
    }

    func stop() {
        if let port { CGEvent.tapEnable(tap: port, enable: false); CFMachPortInvalidate(port) }
        if let source { CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes) }
        port = nil; source = nil
    }

    @MainActor
    fileprivate func decide(_ key: FinderCutState.Key) -> FinderCutState.Action {
        guard let appState else { return .passThrough }
        let finderIsFront = NSWorkspace.shared.frontmostApplication?.bundleIdentifier == "com.apple.finder"
        let editing = finderIsFront && key != .other && FocusInspector.isEditingText()
        let action = appState.finderCut.handle(key, finderIsFront: finderIsFront, editingText: editing,
                                               changeCount: NSPasteboard.general.changeCount, now: Date())
        if action == .rewriteToMove || (key == .escape && finderIsFront) { appState.cutHUD.hide() }
        return action
    }
}

private func keyTapCallback(proxy: CGEventTapProxy, type: CGEventType, event: CGEvent,
                            userInfo: UnsafeMutableRawPointer?) -> Unmanaged<CGEvent>? {
    let passThrough = Unmanaged.passUnretained(event)
    guard let userInfo else { return passThrough }
    let tap = Unmanaged<KeyTap>.fromOpaque(userInfo).takeUnretainedValue()

    if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
        if let port = tap.port { CGEvent.tapEnable(tap: port, enable: true) }
        return passThrough
    }
    if event.getIntegerValueField(.eventSourceUserData) == Paster.syntheticTag { return passThrough }

    let flags = event.flags
    let blocked: CGEventFlags = [.maskShift, .maskAlternate, .maskControl]
    let cmdOnly = flags.contains(.maskCommand) && flags.isDisjoint(with: blocked)
    let noMods = flags.isDisjoint(with: [.maskCommand, .maskShift, .maskAlternate, .maskControl])
    let key: FinderCutState.Key
    switch event.getIntegerValueField(.keyboardEventKeycode) {
    case 7 where cmdOnly: key = .cmdX
    case 8 where cmdOnly: key = .cmdC
    case 9 where cmdOnly: key = .cmdV
    case 53 where noMods: key = .escape
    default: return passThrough
    }

    // Swallow the real key and post a fresh one: changing only the keycode keeps the event's typed
    // character ("x"), so Finder still reads it as ⌘X (Cut, which Finder disables for files).
    let replacement: [CGEvent]
    switch MainActor.assumeIsolated({ tap.decide(key) }) {
    case .rewriteToCopy: replacement = Paster.keyPress(8 /* C */, flags: .maskCommand)
    case .rewriteToMove: replacement = Paster.keyPress(9 /* V */, flags: [.maskCommand, .maskAlternate])
    case .passThrough: return passThrough
    }
    replacement.forEach { $0.tapPostEvent(proxy) }
    return nil
}
