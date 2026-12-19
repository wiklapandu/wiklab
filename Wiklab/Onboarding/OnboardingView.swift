import AppKit
import SwiftUI

@MainActor
final class OnboardingController {
    private var window: NSWindow?

    func show() {
        guard window == nil else { return }
        let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 560, height: 548),
                         styleMask: [.titled, .closable], backing: .buffered, defer: false)
        w.title = "Welcome to Wiklab"
        w.isReleasedWhenClosed = false
        w.contentView = NSHostingView(rootView: OnboardingView { [weak self] in
            Preferences.hasSeenOnboarding = true
            self?.close()
        }.wkWindowRoot())
        w.center()
        NSApp.activate(ignoringOtherApps: true)
        w.makeKeyAndOrderFront(nil)
        window = w
    }

    func close() {
        window?.close()
        window = nil
    }
}

struct OnboardingView: View {
    let onLater: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 14) {
                Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 64, height: 64)
                Text("One permission, two tricks").font(.wkDisplay(28)).foregroundStyle(.wkText)
                Text("Wiklab needs Accessibility access to press keys for you.").font(.wkUI(14)).foregroundStyle(.wkMuted)
                HStack(spacing: 12) {
                    card("↵", accent: false, "Paste for you", "Pick an item in history and it lands right where you were typing.")
                    card("⌘X", accent: true, "Cut in Finder", "Cut files, then press ⌘V in another folder to move them.")
                }
                VStack(alignment: .leading, spacing: 8) {
                    step(1, "Click **Open System Settings** below.")
                    step(2, "In Privacy & Security › Accessibility, turn on Wiklab.")
                    step(3, "Come back. This window closes by itself.", highlighted: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Text("Wiklab never records what you type. Clipboard history works without this permission.")
                    .font(.wkUI(12)).foregroundStyle(.wkMuted)
            }
            .padding(28)
            Spacer(minLength: 0)
            WKDivider()
            HStack(spacing: 12) {
                Circle().fill(.wkAccentSolid).frame(width: 10, height: 10)
                Text("Waiting for permission…").font(.wkMono(12)).foregroundStyle(.wkText)
                Spacer()
                Button("Later", action: onLater).buttonStyle(ChunkyButtonStyle(kind: .plain, height: 44))
                Button("Open System Settings") { Permissions.prompt(); Permissions.openSettings() }
                    .buttonStyle(ChunkyButtonStyle(kind: .primary, height: 44))
            }
            .padding(.horizontal, 20).frame(height: 76).background(.wkElevated)
        }
        .frame(width: 560, height: 548)
        .background(.wkBackground)
    }

    private func card(_ cap: String, accent: Bool, _ title: String, _ body: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                KeyCap(cap, accent ? .accent : .plain)
                Text(title).font(.wkUI(14, .semibold)).foregroundStyle(.wkText)
            }
            Text(body).font(.wkUI(12)).foregroundStyle(.wkMuted).fixedSize(horizontal: false, vertical: true)
        }
        .padding(14).frame(maxWidth: .infinity, alignment: .leading)
        .chunkyCard(fill: WKColor.wkSurface)
        .chunkyShadowRoom()
    }

    private func step(_ n: Int, _ text: LocalizedStringKey, highlighted: Bool = false) -> some View {
        HStack(spacing: 10) {
            Text("\(n)").font(.wkMono(13, .semibold)).foregroundStyle(highlighted ? AnyShapeStyle(.wkOnPrimary) : AnyShapeStyle(.wkText))
                .frame(width: 28, height: 28)
                .background(Circle().fill(highlighted ? AnyShapeStyle(.wkPrimary) : AnyShapeStyle(Color.clear)))
                .overlay(Circle().strokeBorder(.wkOutline, lineWidth: 2))
            Text(text).font(.wkUI(14)).foregroundStyle(.wkText)
        }
    }
}
