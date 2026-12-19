import AppKit
import KeyboardShortcuts
import SwiftUI

struct MenuBarView: View {
    @Environment(AppState.self) private var state
    @AppStorage(Preferences.Key.isPaused) private var isPaused = false
    @AppStorage(Preferences.Key.finderCutEnabled) private var finderCut = true

    var body: some View {
        let shortcut = KeyboardShortcuts.getShortcut(for: .showHistory)?.description ?? "⌥V"
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Text("Wiklab").font(.wkDisplay(18)).foregroundStyle(Color.wkBrown)
                Spacer()
                Circle().fill(isPaused ? Color.wkMuted : Color.wkNavy).frame(width: 8, height: 8)
                Text(isPaused ? "Paused" : "Watching clipboard").font(.wkUI(12, .medium))
                    .foregroundStyle(isPaused ? Color.wkMuted : Color.wkNavy)
            }
            .padding(.horizontal, 10).padding(.vertical, 8)

            if state.clipboardUnreadable {
                Text("Wiklab can't read the clipboard. Allow it in System Settings.")
                    .font(.wkUI(12)).foregroundStyle(Color.wkInk)
                    .padding(8).frame(maxWidth: .infinity, alignment: .leading)
                    .background(RoundedRectangle(cornerRadius: 8).fill(Color.wkCoral))
            }

            Text("RECENT").font(.wkMono(11, .semibold)).tracking(0.88).foregroundStyle(Color.wkMuted)
                .padding(.horizontal, 10).padding(.top, 4)
            ForEach(Array(state.store.recent(5).enumerated()), id: \.element.id) { i, item in
                MenuRow(title: item.displayTitle, mono: item.kind == .link, trailing: KeyCap("⌘\(i + 1)")) { paste(item) }
            }
            MenuRow(title: "Open full history…", trailing: KeyCap(shortcut, color: .wkNavy), navy: true) {
                dismiss(); state.panelController.show()
            }

            DashedDivider().padding(.vertical, 6)
            MenuRow(title: isPaused ? "Resume Wiklab" : "Pause Wiklab", trailing: KeyCap("⌘P")) { isPaused.toggle() }
                .keyboardShortcut("p")
            MenuRow(title: "Finder cut & move", trailing: Text(finderCutStatus).font(.wkMono(11, .semibold))) { finderCut.toggle() }
            MenuRow(title: "Clear history…") { dismiss(); state.confirmClearHistory() }
            MenuRow(title: "Buy me a coffee…") { dismiss(); NSWorkspace.shared.open(Preferences.supportURL) }

            DashedDivider().padding(.vertical, 6)
            if !state.isTrusted {
                MenuRow(title: "Grant Accessibility…") { Permissions.prompt(); Permissions.openSettings() }
            }
            MenuRow(title: "Settings…", trailing: KeyCap("⌘,")) { dismiss(); state.openSettings() }
                .keyboardShortcut(",")
            MenuRow(title: "Quit Wiklab", trailing: KeyCap("⌘Q")) { NSApp.terminate(nil) }
                .keyboardShortcut("q")
        }
        .padding(8)
        .frame(width: 300)
        .fixedSize(horizontal: false, vertical: true)
        .background(GeometryReader { g in
            Color.wkCream.ignoresSafeArea().background(FitWindow(size: g.size))
        })
    }

    /// ON only when the key tap is really running, so a missing permission is visible.
    private var finderCutStatus: String {
        guard finderCut else { return "OFF" }
        if !state.isTrusted { return "NO ACCESS" }
        return state.keyTap != nil ? "ON" : "STARTING…"
    }

    private func dismiss() { NSApp.keyWindow?.orderOut(nil) }

    private func paste(_ item: ClipItem) {
        dismiss()
        NSApp.hide(nil)   // hands focus back to the app the user was in
        Paster.paste(item, into: nil, store: state.store, delay: 0.2)
    }
}

/// MenuBarExtra keeps the window's old height when the content shrinks (e.g. history cleared),
/// leaving bare glass around the panel, so size the window to the content, top edge pinned.
private struct FitWindow: NSViewRepresentable {
    let size: CGSize
    func makeNSView(context: Context) -> NSView { NSView() }
    func updateNSView(_ view: NSView, context: Context) {
        DispatchQueue.main.async {
            guard let w = view.window, size.height > 0, w.contentLayoutRect.size != size else { return }
            var frame = w.frameRect(forContentRect: CGRect(origin: .zero, size: size))
            frame.origin = CGPoint(x: w.frame.minX, y: w.frame.maxY - frame.height)
            w.setFrame(frame, display: true)
        }
    }
}

private struct MenuRow<Trailing: View>: View {
    let title: String
    var mono = false
    var trailing: Trailing
    var navy = false
    let action: () -> Void
    @State private var hover = false

    init(title: String, mono: Bool = false, trailing: Trailing, navy: Bool = false, action: @escaping () -> Void) {
        self.title = title; self.mono = mono; self.trailing = trailing; self.navy = navy; self.action = action
    }

    var body: some View {
        Button(action: action) {
            HStack {
                Text(title).font(mono ? .wkMono(13) : .wkUI(13, navy ? .semibold : .medium)).lineLimit(1)
                    .truncationMode(mono ? .middle : .tail)
                Spacer(minLength: 8)
                trailing
            }
            .foregroundStyle(hover ? Color.wkCream : (navy ? Color.wkNavy : Color.wkBrown))
            .padding(.horizontal, 10).frame(height: 34)
            .background(RoundedRectangle(cornerRadius: 8).fill(hover ? Color.wkNavy : Color.clear))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hover = $0 }
    }
}

private extension MenuRow where Trailing == EmptyView {
    init(title: String, action: @escaping () -> Void) { self.init(title: title, trailing: EmptyView(), action: action) }
}
