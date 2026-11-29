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
                Image(systemName: "scissors").font(.system(size: 22, weight: .bold)).foregroundStyle(Color.wkInk)
                    .frame(width: 52, height: 52)
                    .modifier(RetroCard(radius: 12, shadow: 3, fill: .wkCoral))
                    .padding(.trailing, 3).padding(.bottom, 3)
                VStack(alignment: .leading, spacing: 4) {
                    Text(names.count == 1 ? "1 file cut" : "\(names.count) files cut").font(.wkDisplay(22)).foregroundStyle(Color.wkBrown)
                    // Two lines, so the sentence never wraps around the key cap.
                    HStack(spacing: 4) {
                        Text("Open a folder and press").font(.wkUI(13)).foregroundStyle(Color.wkMuted)
                        KeyCap("⌘V")
                    }
                    .fixedSize()
                    Text("to move them there.").font(.wkUI(13)).foregroundStyle(Color.wkMuted)
                }
            }
            HStack(spacing: 6) {
                ForEach(Array(names.prefix(3).enumerated()), id: \.offset) { _, n in chip(n) }
                if names.count > 3 { chip("+\(names.count - 3) more") }
            }
            DashedDivider()
            HStack(spacing: 8) {
                KeyCap("esc")
                Text("Cancel the move").font(.wkUI(13)).foregroundStyle(Color.wkMuted)
            }
        }
        .padding(20)
        .frame(width: 400, alignment: .leading)
        .modifier(RetroCard())
        .padding(.trailing, 3).padding(.bottom, 3)
    }

    private func chip(_ s: String) -> some View {
        Text(s).font(.wkMono(12)).foregroundStyle(Color.wkBrown).lineLimit(1).truncationMode(.middle)
            .padding(.horizontal, 10).frame(height: 28)
            .background(RoundedRectangle(cornerRadius: 8).fill(Color.wkCreamLight))
            .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(Color.wkBrown, style: StrokeStyle(lineWidth: 2, dash: [4, 3])))
    }
}
