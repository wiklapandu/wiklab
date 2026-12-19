import AppKit
import SwiftUI
import UniformTypeIdentifiers

/// Settings › Themes: pick a theme, follow the system, import one, or start your own from a copy.
struct ThemesTab: View {
    private var store: ThemeStore { .shared }
    @State private var error: String?

    static let examplesURL = URL(string: "https://github.com/wiklapandu/wiklab/tree/main/Wiklab/Resources/Themes")!

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            SettingRow(title: "Follow system light/dark", hint: "Mint in dark mode, Mint Light in light mode. Picking a theme below turns this off.") {
                Toggle("", isOn: Binding(get: { store.followsSystem }, set: { store.followsSystem = $0 }))
                    .toggleStyle(ChunkyToggleStyle()).labelsHidden()
            }
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 16)], spacing: 18) {
                ForEach(store.themes) { t in
                    ThemeCard(theme: t, selected: t.id == store.current.id) { store.select(t) }
                }
                MakeYourOwnCard(action: makeYourOwn)
            }
            if let error {
                Text(error).font(.wkUI(12, .semibold)).foregroundStyle(.wkOnAccent)
                    .padding(10).frame(maxWidth: .infinity, alignment: .leading)
                    .chunkyCard(radius: 10, fill: WKFill(role: .accent))
                    .chunkyShadowRoom()
            }
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 10) { buttons; Spacer(minLength: 0) }
                VStack(alignment: .leading, spacing: 10) { buttons }
            }
            Text("A theme is one small JSON file: colors, gradients and a few style switches. Copy one, change the colors, and drop it in the themes folder.")
                .font(.wkUI(12)).foregroundStyle(.wkMuted).fixedSize(horizontal: false, vertical: true)
        }
        .padding(.vertical, 8)
        .onAppear { store.reload() }
        // Pick up files edited in another app when the user comes back to Settings.
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didBecomeKeyNotification)) { _ in store.reload() }
    }

    @ViewBuilder private var buttons: some View {
        Button("Import theme…", action: importTheme).buttonStyle(ChunkyButtonStyle(kind: .primary))
        Button("Open folder", action: openFolder).buttonStyle(ChunkyButtonStyle(kind: .plain))
        Button("Examples on GitHub") { NSWorkspace.shared.open(Self.examplesURL) }.buttonStyle(ChunkyButtonStyle(kind: .highlight))
    }

    private func importTheme() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.json]
        panel.allowsMultipleSelection = false
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do { try store.importTheme(from: url); error = nil } catch { self.error = error.localizedDescription }
    }

    private func openFolder() {
        try? FileManager.default.createDirectory(at: ThemeStore.userFolder, withIntermediateDirectories: true)
        NSWorkspace.shared.open(ThemeStore.userFolder)
    }

    private func makeYourOwn() {
        let base = store.current
        do {
            let url = try store.makeCopy(of: base, source: store.sourceData(for: base))
            NSWorkspace.shared.activateFileViewerSelecting([url])
            if let t = store.themes.first(where: { $0.id == "user/\(url.deletingPathExtension().lastPathComponent)" }) { store.select(t) }
            error = nil
        } catch {
            self.error = "Couldn't make a copy: \(error.localizedDescription)"
        }
    }
}

/// A theme drawn in its own colors, so the list shows how each one really looks.
private struct ThemeCard: View {
    let theme: Theme
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 8) {
                preview
                HStack(spacing: 6) {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(theme.name).font(.wkUI(13, .bold)).foregroundStyle(.wkText).lineLimit(1)
                        Text(theme.isBuiltIn ? "\(theme.author) · \(theme.isDark ? "dark" : "light")" : "Yours · \(theme.isDark ? "dark" : "light")")
                            .font(.wkUI(11)).foregroundStyle(.wkMuted).lineLimit(1)
                    }
                    Spacer(minLength: 0)
                    HStack(spacing: -5) {
                        dot(.wkAccent); dot(.wkHighlight); dot(.wkPrimary)
                    }
                }
                .padding(.horizontal, 4)
            }
            .padding(8)
            .chunkyCard(radius: 16, fill: WKColor.wkSurface)
            .chunkyShadowRoom()
            .wkTheme(theme)
            .padding(4)
            .overlay(RoundedRectangle(cornerRadius: 20).strokeBorder(selected ? AnyShapeStyle(.wkPrimarySolid) : AnyShapeStyle(Color.clear), lineWidth: 3))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(theme.name) theme")
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private var preview: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                LogoTile(size: 16)
                Text("Wiklab").font(.wkUI(11, .heavy)).foregroundStyle(.wkText)
            }
            row(.text, width: 1)
            row(.link, width: 0.6)
            Capsule().fill(.wkPrimary).frame(height: 14)
                .overlay(Capsule().strokeBorder(.wkOutline, lineWidth: 2))
        }
        .padding(9)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 11).fill(.wkBackground))
        .overlay(RoundedRectangle(cornerRadius: 11).strokeBorder(.wkOutline, lineWidth: 2))
    }

    private func row(_ kind: ClipKind, width: CGFloat) -> some View {
        HStack(spacing: 6) {
            ClipKindIcon(kind: kind, size: 18)
            GeometryReader { g in Capsule().fill(.wkMuted).opacity(0.5).frame(width: g.size.width * width, height: 7) }
                .frame(height: 7)
        }
    }

    private func dot<S: ShapeStyle>(_ s: S) -> some View {
        Circle().fill(s).frame(width: 13, height: 13).overlay(Circle().strokeBorder(.wkOutline, lineWidth: 2))
    }
}

private struct MakeYourOwnCard: View {
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: "plus").font(.system(size: 18, weight: .heavy)).foregroundStyle(.wkOnAccent)
                    .frame(width: 40, height: 40)
                    .chunkyCard(radius: 12, fill: WKFill(role: .highlight), shine: true)
                    .chunkyShadowRoom()
                Text("Make your own").font(.wkUI(13, .bold)).foregroundStyle(.wkText)
                Text("Copies the current theme").font(.wkUI(11)).foregroundStyle(.wkMuted)
            }
            .frame(maxWidth: .infinity, minHeight: 150)
            .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(.wkBorder, style: StrokeStyle(lineWidth: 2.5, dash: [6, 5])))
            .padding(4)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help("Writes an editable copy of the current theme to the themes folder and shows it in Finder")
    }
}
