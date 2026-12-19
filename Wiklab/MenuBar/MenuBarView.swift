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
            HStack(spacing: 10) {
                LogoTile(size: 30)
                Text("Wiklab").font(.wkDisplay(18)).foregroundStyle(.wkText)
                Spacer()
                Button { isPaused.toggle() } label: {
                    HStack(spacing: 6) {
                        Circle().fill(isPaused ? AnyShapeStyle(.wkMuted) : AnyShapeStyle(.wkPrimarySolid)).frame(width: 7, height: 7)
                        Text(isPaused ? "Paused" : "Watching").font(.wkUI(12, .semibold))
                    }
                    .foregroundStyle(isPaused ? AnyShapeStyle(.wkMuted) : AnyShapeStyle(.wkText))
                    .padding(.horizontal, 10).frame(height: 24)
                    .background(Capsule().fill(.wkElevated))
                }
                .buttonStyle(.plain)
                .help(isPaused ? "Resume watching the clipboard" : "Pause Wiklab")
            }
            .padding(.horizontal, 8).padding(.top, 4).padding(.bottom, 8)

            if state.clipboardUnreadable {
                Text("Wiklab can't read the clipboard. Allow it in System Settings.")
                    .font(.wkUI(12)).foregroundStyle(.wkOnAccent)
                    .padding(8).frame(maxWidth: .infinity, alignment: .leading)
                    .chunkyCard(radius: 10, fill: WKFill(role: .accent))
                    .chunkyShadowRoom()
            }

            Text("RECENT").font(.wkUI(11, .bold)).tracking(1).foregroundStyle(.wkMuted)
                .padding(.horizontal, 10).padding(.top, 4).padding(.bottom, 2)
            ForEach(Array(state.store.recent(5).enumerated()), id: \.element.id) { i, item in
                MenuRow(title: item.displayTitle, mono: item.kind == .link, icon: item.kind, trailing: KeyCap("⌘\(i + 1)", .muted)) { paste(item) }
            }
            Button {
                dismiss(); state.panelController.show()
            } label: {
                HStack(spacing: 8) {
                    Text("Open full history")
                    KeyCap(shortcut, .onPrimary)
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(ChunkyButtonStyle(kind: .primary, height: 40))
            .padding(.horizontal, 2).padding(.top, 8).padding(.bottom, 4)

            WKDivider().padding(.vertical, 6).padding(.horizontal, 4)
            MenuRow(title: isPaused ? "Resume Wiklab" : "Pause Wiklab", trailing: KeyCap("⌘P", .muted)) { isPaused.toggle() }
                .keyboardShortcut("p")
            MenuRow(title: "Finder cut & move", trailing: Text(finderCutStatus).font(.wkMono(11, .semibold))) { finderCut.toggle() }
            MenuRow(title: "Clear history…") { dismiss(); state.confirmClearHistory() }
            MenuRow(title: "Buy me a coffee…", trailing: Image(systemName: "heart.fill").foregroundStyle(.wkAccentSolid)) {
                dismiss(); NSWorkspace.shared.open(Preferences.supportURL)
            }

            WKDivider().padding(.vertical, 6).padding(.horizontal, 4)
            if !state.isTrusted {
                MenuRow(title: "Grant Accessibility…") { Permissions.prompt(); Permissions.openSettings() }
            }
            MenuRow(title: "Settings…", trailing: KeyCap("⌘,", .muted)) { dismiss(); state.openSettings() }
                .keyboardShortcut(",")
            MenuRow(title: "Quit Wiklab", trailing: KeyCap("⌘Q", .muted)) { NSApp.terminate(nil) }
                .keyboardShortcut("q")
        }
        .padding(10)
        .frame(width: 300)
        .fixedSize(horizontal: false, vertical: true)
        .background(GeometryReader { g in
            Rectangle().fill(.wkSurface).ignoresSafeArea().background(FitWindow(size: g.size))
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
    var icon: ClipKind?
    var trailing: Trailing
    let action: () -> Void
    @State private var hover = false

    init(title: String, mono: Bool = false, icon: ClipKind? = nil, trailing: Trailing, action: @escaping () -> Void) {
        self.title = title; self.mono = mono; self.icon = icon; self.trailing = trailing; self.action = action
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                if let icon { ClipKindIcon(kind: icon, size: 28) }
                Text(title).font(mono ? .wkMono(13) : .wkUI(13, .medium)).lineLimit(1)
                    .truncationMode(mono ? .middle : .tail)
                Spacer(minLength: 8)
                trailing.foregroundStyle(hover ? AnyShapeStyle(.wkSelectionMuted) : AnyShapeStyle(.wkMuted))
            }
            .foregroundStyle(hover ? AnyShapeStyle(.wkSelectionText) : AnyShapeStyle(.wkText))
            .padding(.horizontal, icon == nil ? 10 : 6).frame(height: icon == nil ? 34 : 38)
            .background(RoundedRectangle(cornerRadius: 10).fill(hover ? AnyShapeStyle(.wkSelection) : AnyShapeStyle(Color.clear)))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hover = $0 }
    }
}

private extension MenuRow where Trailing == EmptyView {
    init(title: String, action: @escaping () -> Void) { self.init(title: title, trailing: EmptyView(), action: action) }
}
