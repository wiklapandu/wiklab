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
                Text("One permission, two tricks").font(.wkDisplay(28)).foregroundStyle(Color.wkBrown)
                Text("Wiklab needs Accessibility access to press keys for you.").font(.wkUI(14)).foregroundStyle(Color.wkMuted)
                HStack(spacing: 12) {
                    card("↵", .wkBrown, "Paste for you", "Pick an item in history and it lands right where you were typing.")
                    card("⌘X", .wkCoral, "Cut in Finder", "Cut files, then press ⌘V in another folder to move them.")
                }
                VStack(alignment: .leading, spacing: 8) {
                    step(1, "Click **Open System Settings** below.")
                    step(2, "In Privacy & Security › Accessibility, turn on Wiklab.")
                    step(3, "Come back. This window closes by itself.", navy: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Text("Wiklab never records what you type. Clipboard history works without this permission.")
                    .font(.wkUI(12)).foregroundStyle(Color.wkMuted)
            }
            .padding(28)
            Spacer(minLength: 0)
            Rectangle().fill(Color.wkBrown).frame(height: 2)
            HStack(spacing: 12) {
                Circle().fill(Color.wkCoral).frame(width: 10, height: 10)
                Text("Waiting for permission…").font(.wkMono(12)).foregroundStyle(Color.wkBrown)
                Spacer()
                Button("Later", action: onLater).buttonStyle(RetroButtonStyle(fill: .wkCreamLight, text: .wkBrown, height: 44))
                Button("Open System Settings") { Permissions.prompt(); Permissions.openSettings() }
                    .buttonStyle(RetroButtonStyle(fill: .wkNavy, text: .wkCream, height: 44))
            }
            .padding(.horizontal, 20).frame(height: 76).background(Color.wkCreamDark)
        }
        .frame(width: 560, height: 548)
        .background(Color.wkCream)
    }

    private func card(_ cap: String, _ capFill: Color, _ title: String, _ body: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                KeyCap(cap, fill: capFill == .wkCoral ? .wkCoral : .clear, color: capFill == .wkCoral ? .wkInk : .wkBrown)
                    .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(Color.wkBrown, lineWidth: 2))
                Text(title).font(.wkUI(14, .semibold)).foregroundStyle(Color.wkBrown)
            }
            Text(body).font(.wkUI(12)).foregroundStyle(Color.wkMuted).fixedSize(horizontal: false, vertical: true)
        }
        .padding(14).frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 10).fill(Color.wkCreamLight))
        .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(Color.wkBrown, lineWidth: 2))
    }

    private func step(_ n: Int, _ text: LocalizedStringKey, navy: Bool = false) -> some View {
        HStack(spacing: 10) {
            Text("\(n)").font(.wkMono(13, .semibold)).foregroundStyle(navy ? Color.wkCream : Color.wkBrown)
                .frame(width: 28, height: 28)
                .background(Circle().fill(navy ? Color.wkNavy : Color.clear))
                .overlay(Circle().strokeBorder(Color.wkBrown, lineWidth: 2))
            Text(text).font(.wkUI(14)).foregroundStyle(Color.wkBrown)
        }
    }
}
