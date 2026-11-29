import AppKit
import SwiftUI

@MainActor
final class HistoryPanelController {
    private let store: HistoryStore
    private let vm: HistoryViewModel
    private let panel = HistoryPanel()
    private var previousApp: NSRunningApplication?
    private var monitor: Any?

    init(store: HistoryStore) {
        self.store = store
        vm = HistoryViewModel(store: store)
        let host = NSHostingView(rootView: HistoryListView(vm: vm) { [weak self] item in self?.paste(item) }.wkWindowRoot())
        host.sizingOptions = []   // the window decides the size, so the user can resize it
        panel.contentView = host
        panel.onClose = { [weak self] in self?.removeMonitor() }
    }

    func toggle() { panel.isVisible ? close() : show() }

    func show() {
        previousApp = NSWorkspace.shared.frontmostApplication
        vm.reset()
        position()
        panel.makeKeyAndOrderFront(nil)
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] e in
            (MainActor.assumeIsolated { self?.handle(e) } ?? false) ? nil : e
        }
    }

    func close() { panel.close() }

    private func removeMonitor() {
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
    }

    /// Top-left at the mouse, clamped into the visible area of that screen.
    private func position() {
        let mouse = NSEvent.mouseLocation
        guard let screen = NSScreen.screens.first(where: { $0.frame.contains(mouse) }) ?? NSScreen.main else { return }
        let v = screen.visibleFrame
        let size = HistoryPanel.clamped(Preferences.panelSize, to: v.size)
        panel.setContentSize(size)
        let x = min(max(mouse.x, v.minX), v.maxX - size.width)
        let y = min(max(mouse.y - size.height, v.minY), v.maxY - size.height)
        panel.setFrameOrigin(NSPoint(x: x, y: y))
    }

    /// true = key swallowed.
    private func handle(_ e: NSEvent) -> Bool {
        let items = vm.items
        let mods = e.modifierFlags.intersection(.deviceIndependentFlagsMask)
        if mods == .command, e.keyCode == 51 {   // ⌘⌫ removes the selected clip
            if let item = vm.selected(in: items) { vm.delete(item) }
            return true
        }
        if mods == .command, let ch = e.charactersIgnoringModifiers {
            if ch == "f" { vm.focusTick += 1; return true }
            if let n = Int(ch), (1...9).contains(n) {
                if items.indices.contains(n - 1) { paste(items[n - 1]) }
                return true
            }
        }
        switch e.keyCode {
        case 126: vm.move(-1, count: items.count); return true
        case 125: vm.move(1, count: items.count); return true
        case 36:  if let item = vm.selected(in: items) { paste(item) }; return true
        case 53:  if vm.confirmingClear { vm.confirmingClear = false } else { close() }; return true
        default:  return false
        }
    }

    private func paste(_ item: ClipItem) {
        guard Permissions.isTrusted else {
            // No Accessibility: copy only, tell the user to press ⌘V themselves.
            Paster.write(item)
            store.touch(item)
            vm.toast = "Copied, press ⌘V"
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak self] in self?.close() }
            return
        }
        close()   // before pasting, so ⌘V goes to the previous app
        Paster.paste(item, into: previousApp, store: store)
    }
}
