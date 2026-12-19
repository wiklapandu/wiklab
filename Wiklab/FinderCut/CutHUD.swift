import AppKit
import SwiftUI

@MainActor
final class CutHUD {
    private var panel: NSPanel?
    private var hideTimer: Timer?

    func show(fileURLs: [URL]) {
        hide()
        let host = NSHostingView(rootView: CutHUDView(names: fileURLs.map(\.lastPathComponent)).wkWindowRoot())
        let size = host.fittingSize
        let p = NSPanel(contentRect: NSRect(origin: .zero, size: size),
                        styleMask: [.nonactivatingPanel, .borderless], backing: .buffered, defer: false)
        p.isFloatingPanel = true; p.level = .floating; p.isOpaque = false
        p.backgroundColor = .clear; p.hasShadow = false; p.ignoresMouseEvents = true
        p.isReleasedWhenClosed = false
        p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
        p.contentView = host
        let mouse = NSEvent.mouseLocation
        let screen = NSScreen.screens.first { $0.frame.contains(mouse) } ?? NSScreen.main
        if let f = screen?.visibleFrame {
            p.setFrameOrigin(NSPoint(x: f.midX - size.width / 2, y: f.minY + 120))
        }
        p.orderFrontRegardless()
        panel = p
        hideTimer = Timer.scheduledTimer(withTimeInterval: 8, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated { self?.hide() }
        }
    }

    func hide() {
        hideTimer?.invalidate(); hideTimer = nil
        panel?.close(); panel = nil
    }
}

struct CutHUDView: View {
    let names: [String]
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 16) {
                Image(systemName: "scissors").font(.system(size: 22, weight: .bold)).foregroundStyle(.wkOnAccent)
                    .frame(width: 52, height: 52)
                    .chunkyCard(fill: WKFill(role: .accent), shine: true)
                    .chunkyShadowRoom()
                VStack(alignment: .leading, spacing: 4) {
                    Text(names.count == 1 ? "1 file cut" : "\(names.count) files cut").font(.wkDisplay(22)).foregroundStyle(.wkText)
                    // Two lines, so the sentence never wraps around the key cap.
                    HStack(spacing: 4) {
                        Text("Open a folder and press").font(.wkUI(13)).foregroundStyle(.wkMuted)
                        KeyCap("⌘V")
                    }
                    .fixedSize()
                    Text("to move them there.").font(.wkUI(13)).foregroundStyle(.wkMuted)
                }
            }
            HStack(spacing: 6) {
                ForEach(Array(names.prefix(3).enumerated()), id: \.offset) { _, n in chip(n) }
                if names.count > 3 { chip("+\(names.count - 3) more") }
            }
            WKDivider()
            HStack(spacing: 8) {
                KeyCap("esc")
                Text("Cancel the move").font(.wkUI(13)).foregroundStyle(.wkMuted)
            }
        }
        .padding(20)
        .frame(width: 400, alignment: .leading)
        .chunkyCard(radius: 20)
        .chunkyShadowRoom()
    }

    private func chip(_ s: String) -> some View {
        Text(s).font(.wkMono(12)).foregroundStyle(.wkText).lineLimit(1).truncationMode(.middle)
            .padding(.horizontal, 10).frame(height: 28)
            .background(RoundedRectangle(cornerRadius: 9).fill(.wkSurface))
            .overlay(RoundedRectangle(cornerRadius: 9).strokeBorder(.wkMuted, style: StrokeStyle(lineWidth: 2, dash: [4, 3])))
    }
}
