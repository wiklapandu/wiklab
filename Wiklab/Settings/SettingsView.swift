import AppKit
import KeyboardShortcuts
import ServiceManagement
import SwiftUI

struct SettingsView: View {
    private enum Tab: String, CaseIterable { case general = "General", privacy = "Privacy" }
    @State private var tab: Tab = .general

    var body: some View {
        HStack(spacing: 0) {
            sidebar
            Rectangle().fill(Color.wkBrown).frame(width: 2)
            ScrollView {
                VStack(spacing: 0) {
                    switch tab {
                    case .general: GeneralTab()
                    case .privacy: PrivacyTab()
                    }
                }
                .padding(.horizontal, 28).padding(.vertical, 12)
            }
            .background(Color.wkCream)
        }
        .frame(width: 680, height: 548)
    }

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 6) {
            ForEach(Tab.allCases, id: \.self) { t in
                Button { tab = t } label: {
                    Text(t.rawValue).font(.wkUI(14, .semibold))
                        .foregroundStyle(tab == t ? Color.wkCream : Color.wkBrown)
                        .padding(.horizontal, 12).frame(maxWidth: .infinity, minHeight: 34, alignment: .leading)
                        .background(RoundedRectangle(cornerRadius: 8).fill(tab == t ? Color.wkBrown : Color.clear))
                }
                .buttonStyle(.plain)
            }
            Spacer()
            Text("Wiklab \(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0")")
                .font(.wkMono(11)).foregroundStyle(Color.wkMuted)
        }
        .padding(14).frame(width: 180).background(Color.wkCreamDark)
    }
}

private struct SettingRow<Control: View>: View {
    let title: String, hint: String
    @ViewBuilder var control: Control
    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .top, spacing: 16) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(title).font(.wkUI(14, .semibold)).foregroundStyle(Color.wkBrown)
                    Text(hint).font(.wkUI(12)).foregroundStyle(Color.wkMuted).fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 8)
                control
            }
            .padding(.vertical, 16)
            DashedDivider()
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
                        Text("\(n)").font(.wkMono(12, .semibold))
                            .foregroundStyle(maxItems == n ? Color.wkCream : Color.wkBrown)
                            .frame(width: 48, height: 28)
                            .background(maxItems == n ? Color.wkBrown : Color.clear)
                    }
                    .buttonStyle(.plain)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 8))
            .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(Color.wkBrown, lineWidth: 2))
        }
        SettingRow(title: "Finder cut & move", hint: "⌘X then ⌘V moves files in Finder instead of copying them.") {
            Toggle("", isOn: $finderCut).toggleStyle(RetroToggleStyle()).labelsHidden()
        }
        SettingRow(title: "Launch at login", hint: "Start Wiklab quietly in the menu bar.") {
            Toggle("", isOn: Binding(get: { launchAtLogin }, set: setLaunchAtLogin))
                .toggleStyle(RetroToggleStyle()).labelsHidden()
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
            Toggle("", isOn: $isPaused).toggleStyle(RetroToggleStyle()).labelsHidden()
        }
        SettingRow(title: "Skip passwords", hint: "Items that password managers mark as secret are never saved.") {
            Toggle("", isOn: .constant(true)).toggleStyle(RetroToggleStyle()).labelsHidden()
                .disabled(true).opacity(0.6)
        }
        SettingRow(title: "Ignored apps", hint: "Wiklab never saves what you copy in these apps.") {
            VStack(alignment: .trailing, spacing: 8) {
                ScrollView {
                    VStack(spacing: 0) {
                        ForEach(ignored, id: \.self) { id in
                            VStack(alignment: .leading, spacing: 1) {
                                Text(appName(id)).font(.wkUI(13, .medium))
                                Text(id).font(.wkMono(11)).foregroundStyle(selected == id ? Color.wkNavySub : Color.wkMuted)
                            }
                            .foregroundStyle(selected == id ? Color.wkCream : Color.wkBrown)
                            .padding(.horizontal, 10).padding(.vertical, 6)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(selected == id ? Color.wkNavy : Color.clear)
                            .contentShape(Rectangle())
                            .onTapGesture { selected = id }
                        }
                    }
                }
                .frame(width: 280, height: 120)
                .background(Color.wkCreamLight)
                .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(Color.wkBrown, lineWidth: 2))
                .clipShape(RoundedRectangle(cornerRadius: 8))
                HStack(spacing: 8) {
                    Button("Add app…", action: addApp).buttonStyle(RetroButtonStyle(fill: .wkCreamLight, text: .wkBrown, height: 30))
                    Button("Remove") { remove() }.buttonStyle(RetroButtonStyle(fill: .wkCreamLight, text: .wkBrown, height: 30))
                        .disabled(selected == nil)
                }
            }
        }
        SettingRow(title: "Clear history", hint: "Deletes all \(state.store.count) saved items. You can't undo this.") {
            Button("Clear history…") { state.confirmClearHistory() }
                .buttonStyle(RetroButtonStyle(fill: .wkCoral, text: .wkInk))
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
