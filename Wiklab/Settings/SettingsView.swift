import AppKit
import KeyboardShortcuts
import ServiceManagement
import SwiftUI
import WebKit

/// The Settings window. Owned here instead of a SwiftUI `Settings` scene, which can only be opened
/// from inside a view; this one also opens from the `wiklab` command line tool.
@MainActor
final class SettingsController {
    private var window: NSWindow?

    func show(state: AppState) {
        if window == nil {
            let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 680, height: 548),
                             styleMask: [.titled, .closable, .miniaturizable, .resizable],
                             backing: .buffered, defer: false)
            w.title = "Wiklab Settings"
            w.isReleasedWhenClosed = false
            w.collectionBehavior.insert(.fullScreenPrimary)   // green button enters full screen
            w.contentMinSize = SettingsView.minSize
            w.contentView = NSHostingView(rootView: SettingsView().environment(state).wkWindowRoot())
            w.center()
            w.setFrameAutosaveName("WiklabSettings")   // remembers size and position between opens
            window = w
        }
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }
}

struct SettingsView: View {
    /// Below this the sidebar and setting rows start to clip.
    static let minSize = NSSize(width: 600, height: 440)
    enum Tab: String, CaseIterable { case general = "General", themes = "Themes", privacy = "Privacy", support = "Support" }
    @State private var tab: Tab

    init(tab: Tab = .general) { _tab = State(initialValue: tab) }

    var body: some View {
        HStack(spacing: 0) {
            sidebar
            Rectangle().fill(.wkOutline).frame(width: 2)
            ScrollView {
                VStack(spacing: 0) {
                    switch tab {
                    case .general: GeneralTab()
                    case .themes: ThemesTab()
                    case .privacy: PrivacyTab()
                    case .support: SupportTab()
                    }
                }
                .padding(.horizontal, 28).padding(.vertical, 12)
            }
            .background(.wkBackground)
        }
        .frame(minWidth: Self.minSize.width, maxWidth: .infinity, minHeight: Self.minSize.height, maxHeight: .infinity)
    }

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(Tab.allCases, id: \.self) { t in
                let on = tab == t
                Button { tab = t } label: {
                    Text(t.rawValue).font(.wkUI(14, .semibold))
                        .foregroundStyle(on ? AnyShapeStyle(.wkOnPrimary) : AnyShapeStyle(.wkMuted))
                        .padding(.horizontal, 12).frame(maxWidth: .infinity, minHeight: 34, alignment: .leading)
                        .modifier(SidebarFill(on: on))
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            Spacer()
            Text("Wiklab \(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0")")
                .font(.wkMono(11)).foregroundStyle(.wkMuted)
        }
        .padding(14).frame(width: 180).background(.wkElevated)
    }
}

/// The selected sidebar tab is a small chunky primary button.
private struct SidebarFill: ViewModifier {
    let on: Bool
    @Environment(\.wkTheme) private var t
    func body(content: Content) -> some View {
        if on && t.simpleButtons { content.background(RoundedRectangle(cornerRadius: 10).fill(t.primarySolid)) }
        else if on { content.chunkyCard(radius: 11, fill: WKFill(role: .primary), shine: true).chunkyShadowRoom() } else { content }
    }
}

struct SettingRow<Control: View>: View {
    let title: String, hint: String
    @ViewBuilder var control: Control
    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .top, spacing: 16) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(title).font(.wkUI(14, .semibold)).foregroundStyle(.wkText)
                    Text(hint).font(.wkUI(12)).foregroundStyle(.wkMuted).fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 8)
                control
            }
            .padding(.vertical, 16)
            WKDivider()
        }
    }
}

private struct GeneralTab: View {
    @AppStorage(Preferences.Key.maxItems) private var maxItems = 200
    @AppStorage(Preferences.Key.finderCutEnabled) private var finderCut = true
    @State private var launchAtLogin = SMAppService.mainApp.status == .enabled

    var body: some View {
        SettingRow(title: "Open history", hint: "⌥V normally types √. Pick another shortcut if you need that character.") {
            KeyboardShortcuts.Recorder(for: .showHistory)
        }
        SettingRow(title: "Keep history", hint: "Older items are removed first.") {
            HStack(spacing: 0) {
                ForEach(Preferences.maxItemsChoices, id: \.self) { n in
                    Button { maxItems = n } label: {
                        Text(verbatim: "\(n)").font(.wkMono(12, .semibold))
                            .foregroundStyle(maxItems == n ? AnyShapeStyle(.wkOnPrimary) : AnyShapeStyle(.wkText))
                            .frame(width: 48, height: 28)
                            .background(maxItems == n ? AnyShapeStyle(.wkPrimary) : AnyShapeStyle(.wkSurface))
                    }
                    .buttonStyle(.plain)
                }
            }
            .chunkyCard(radius: 10, fill: WKColor.wkSurface)
            .chunkyShadowRoom()
        }
        SettingRow(title: "Finder cut & move", hint: "⌘X then ⌘V moves files in Finder instead of copying them.") {
            Toggle("", isOn: $finderCut).toggleStyle(ChunkyToggleStyle()).labelsHidden()
        }
        SettingRow(title: "Launch at login", hint: "Start Wiklab quietly in the menu bar.") {
            Toggle("", isOn: Binding(get: { launchAtLogin }, set: setLaunchAtLogin))
                .toggleStyle(ChunkyToggleStyle()).labelsHidden()
        }
    }

    private func setLaunchAtLogin(_ on: Bool) {
        do {
            if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
        } catch {
            let alert = NSAlert(error: error)
            alert.runModal()
        }
        launchAtLogin = SMAppService.mainApp.status == .enabled
    }
}

private struct PrivacyTab: View {
    @Environment(AppState.self) private var state
    @AppStorage(Preferences.Key.isPaused) private var isPaused = false
    @AppStorage(Preferences.Key.ignoredBundleIDs) private var ignoredRaw = Preferences.defaultIgnored
    @State private var selected: String?

    private var ignored: [String] { Preferences.parseIgnored(ignoredRaw) }

    var body: some View {
        SettingRow(title: "Pause Wiklab", hint: "Stop saving new copies until you turn this off.") {
            Toggle("", isOn: $isPaused).toggleStyle(ChunkyToggleStyle()).labelsHidden()
        }
        SettingRow(title: "Skip passwords", hint: "Items that password managers mark as secret are never saved.") {
            Toggle("", isOn: .constant(true)).toggleStyle(ChunkyToggleStyle()).labelsHidden()
                .disabled(true).opacity(0.6)
        }
        SettingRow(title: "Ignored apps", hint: "Wiklab never saves what you copy in these apps.") {
            VStack(alignment: .trailing, spacing: 8) {
                ScrollView {
                    VStack(spacing: 0) {
                        ForEach(ignored, id: \.self) { id in
                            VStack(alignment: .leading, spacing: 1) {
                                Text(appName(id)).font(.wkUI(13, .medium))
                                Text(id).font(.wkMono(11)).foregroundStyle(selected == id ? AnyShapeStyle(.wkSelectionMuted) : AnyShapeStyle(.wkMuted))
                            }
                            .foregroundStyle(selected == id ? AnyShapeStyle(.wkSelectionText) : AnyShapeStyle(.wkText))
                            .padding(.horizontal, 10).padding(.vertical, 6)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(selected == id ? AnyShapeStyle(.wkSelection) : AnyShapeStyle(Color.clear))
                            .contentShape(Rectangle())
                            .onTapGesture { selected = id }
                        }
                    }
                }
                .frame(width: 280, height: 120)
                .chunkyCard(radius: 12, fill: WKColor.wkSurface)
                .chunkyShadowRoom()
                HStack(spacing: 8) {
                    Button("Add app…", action: addApp).buttonStyle(ChunkyButtonStyle(kind: .plain, height: 30))
                    Button("Remove") { remove() }.buttonStyle(ChunkyButtonStyle(kind: .plain, height: 30))
                        .disabled(selected == nil)
                }
            }
        }
        SettingRow(title: "Clear history", hint: "Deletes all \(state.store.count) saved items. You can't undo this.") {
            Button("Clear history…") { state.confirmClearHistory() }
                .buttonStyle(ChunkyButtonStyle(kind: .accent))
        }
    }

    private func appName(_ id: String) -> String {
        guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: id) else { return id }
        return FileManager.default.displayName(atPath: url.path).replacingOccurrences(of: ".app", with: "")
    }

    private func addApp() {
        let panel = NSOpenPanel()
        panel.directoryURL = URL(fileURLWithPath: "/Applications")
        panel.allowedContentTypes = [.application]
        panel.allowsMultipleSelection = false
        guard panel.runModal() == .OK, let url = panel.url,
              let id = Bundle(url: url)?.bundleIdentifier, !ignored.contains(id) else { return }
        ignoredRaw = (ignored + [id]).joined(separator: "\n")
        selected = id
    }

    private func remove() {
        guard let selected else { return }
        ignoredRaw = ignored.filter { $0 != selected }.joined(separator: "\n")
        self.selected = nil
    }
}

private struct SupportTab: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Image(systemName: "cup.and.saucer").font(.system(size: 26, weight: .bold)).foregroundStyle(.wkOnAccent)
                .frame(width: 52, height: 52)
                .chunkyCard(fill: WKFill(role: .accent), shine: true)
                .chunkyShadowRoom()
                .accessibilityHidden(true)
            Text("Buy me a coffee").font(.wkDisplay(28)).foregroundStyle(.wkText)
            Text("Wiklab is free and has no ads or tracking. If it saves you time, a small tip helps keep it growing: new features, fixes and updates.")
                .font(.wkUI(14)).foregroundStyle(.wkMuted).fixedSize(horizontal: false, vertical: true)
            Button("Buy me a coffee…") { NSWorkspace.shared.open(Preferences.supportURL) }
                .buttonStyle(ChunkyButtonStyle(kind: .accent, height: 44))
            Text("Opens Saweria in your browser. You can pay with QRIS, e-wallets or bank transfer.")
                .font(.wkUI(12)).foregroundStyle(.wkMuted)
            WKDivider().padding(.top, 8)
            HStack {
                Text("Top supporters").font(.wkUI(14, .semibold)).foregroundStyle(.wkText)
                Spacer()
                Button("Open in browser") { NSWorkspace.shared.open(Preferences.leaderboardURL) }
                    .buttonStyle(.plain).font(.wkUI(12, .semibold)).foregroundStyle(.wkPrimarySolid)
            }
            LeaderboardView(url: Preferences.leaderboardURL)
                .frame(height: 280)
                .chunkyCard(radius: 12, fill: WKColor.wkSurface)
                .chunkyShadowRoom()
                .accessibilityLabel("Top supporters leaderboard")
            Text("Thank you for using Wiklab.").font(.wkUI(13, .semibold)).foregroundStyle(.wkText)
        }
        .padding(.vertical, 16)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// The Saweria leaderboard widget in a web view. It stays on saweria.co; any other link opens in the browser.
private struct LeaderboardView: NSViewRepresentable {
    let url: URL
    @Environment(\.wkTheme) private var theme

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeNSView(context: Context) -> WKWebView {
        let web = WKWebView(frame: .zero, configuration: WKWebViewConfiguration())
        web.navigationDelegate = context.coordinator
        web.underPageBackgroundColor = NSColor(theme.surface)
        web.load(URLRequest(url: url))
        return web
    }

    func updateNSView(_ nsView: WKWebView, context: Context) {}

    final class Coordinator: NSObject, WKNavigationDelegate {
        func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
                     decisionHandler: @escaping @MainActor (WKNavigationActionPolicy) -> Void) {
            let host = action.request.url?.host ?? ""
            // Only the main page is kept on saweria.co; the widget's own frames load from wherever it needs.
            if action.targetFrame?.isMainFrame == false || host == "saweria.co" || host.hasSuffix(".saweria.co") || action.request.url?.scheme == "about" {
                decisionHandler(.allow)
            } else {
                if let url = action.request.url, action.navigationType == .linkActivated { NSWorkspace.shared.open(url) }
                decisionHandler(.cancel)
            }
        }
    }
}
