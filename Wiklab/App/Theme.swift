import AppKit
import Observation
import SwiftUI

// MARK: - Theme

/// Every color and shape the app draws with. Built-in themes ship as JSON in Resources/Themes;
/// people add their own to Application Support/Wiklab/Themes (see `ThemeFile` for the format).
struct Theme: Identifiable, Equatable {
    enum FontStyle: String { case rounded, classic }

    var id: String
    var name: String
    var author: String
    var isDark: Bool
    var isBuiltIn = true

    var background: Color      // window and panel ground
    var surface: Color         // inputs, list boxes, cards
    var elevated: Color        // footers, sidebar, key caps, toggle off
    var border: Color          // hairlines and dividers
    var text: Color
    var textMuted: Color
    var outline: Color         // chunky outlines and the drop shadow
    var selection: Color       // selected row
    var selectionText: Color
    var selectionTextMuted: Color
    var onPrimary: Color       // text and icons on the primary gradient
    var onAccent: Color        // text and icons on the accent gradient
    var primary: [Color]       // buttons, active chips, toggle on, logo
    var accent: [Color]        // destructive, cut badge, attention
    var highlight: [Color]     // secondary buttons

    var font: FontStyle
    var outlineWidth: CGFloat
    var radius: CGFloat
    var shadow: CGSize         // hard drop shadow offset
    var shine: Bool            // the two little highlight dots on filled shapes
    var simpleButtons = false  // flat buttons instead of outlined, shadowed ones
    var dashedDividers: Bool
}

extension Theme {
    static let defaultID = "mint"
    static let defaultLightID = "mint-light"

    /// Used when nothing is loaded yet (tests, previews) and as the base every theme file merges over.
    static let fallbackDark = Theme(
        id: "mint", name: "Mint", author: "Wiklab", isDark: true,
        background: Color(hex: 0x101C20), surface: Color(hex: 0x17282D), elevated: Color(hex: 0x20383C),
        border: Color(hex: 0x30494B), text: Color(hex: 0xD6E8E4), textMuted: Color(hex: 0xA6C0BA),
        outline: Color(hex: 0x07191C), selection: Color(hex: 0x1E3F3D), selectionText: Color(hex: 0xD6E8E4),
        selectionTextMuted: Color(hex: 0xA6C0BA), onPrimary: Color(hex: 0x07191C), onAccent: Color(hex: 0x07191C),
        primary: [Color(hex: 0x79E1D4), Color(hex: 0x55CDBF), Color(hex: 0x269C99)],
        accent: [Color(hex: 0xFF9A91), Color(hex: 0xF87978), Color(hex: 0xD84E5A)],
        highlight: [Color(hex: 0xFFE77A), Color(hex: 0xFFD85D), Color(hex: 0xD7A82F)],
        font: .rounded, outlineWidth: 3, radius: 14, shadow: CGSize(width: 0, height: 4), shine: true, dashedDividers: false)

    static let fallbackLight = Theme(
        id: "mint-light", name: "Mint Light", author: "Wiklab", isDark: false,
        background: Color(hex: 0xF7FAF9), surface: Color(hex: 0xFFFFFF), elevated: Color(hex: 0xE7EFED),
        border: Color(hex: 0xDCE8E4), text: Color(hex: 0x263B3A), textMuted: Color(hex: 0x526B68),
        outline: Color(hex: 0x173B39), selection: Color(hex: 0xDDF3EE), selectionText: Color(hex: 0x263B3A),
        selectionTextMuted: Color(hex: 0x526B68), onPrimary: Color(hex: 0xFFFFFF), onAccent: Color(hex: 0x173B39),
        primary: [Color(hex: 0x3FB3AC), Color(hex: 0x209D91), Color(hex: 0x1A8379)],
        accent: [Color(hex: 0xFFA09A), Color(hex: 0xF47776), Color(hex: 0xE0605F)],
        highlight: [Color(hex: 0xB7E78E), Color(hex: 0x8FD477), Color(hex: 0x6FBE5C)],
        font: .rounded, outlineWidth: 3, radius: 14, shadow: CGSize(width: 0, height: 4), shine: true, dashedDividers: false)

    /// The flat middle color of a gradient, for places that need one color.
    var primarySolid: Color { primary[primary.count / 2] }
    var accentSolid: Color { accent[accent.count / 2] }
}

// MARK: - Theme file (untrusted input)

/// The JSON format. Every key is optional: anything missing or malformed comes from Mint (or Mint Light
/// for `"appearance": "light"`), so a theme can be as small as a name and two colors.
struct ThemeFile: Codable {
    struct Colors: Codable {
        var background, surface, elevated, border, text, textMuted, outline: String?
        var selection, selectionText, selectionTextMuted, onPrimary, onAccent: String?
    }
    struct Gradients: Codable { var primary, accent, highlight: [String]? }
    struct Style: Codable {
        var buttons: String?   // "chunky" (default) or "simple"
        var font: String?
        var outline, radius: Double?
        var shadow: [Double]?
        var shine, dashedDividers: Bool?
    }
    var name, author, appearance: String?
    var colors: Colors?
    var gradients: Gradients?
    var style: Style?

    static let maxBytes = 64 * 1024

    /// nil when the data is too big or isn't a JSON theme at all.
    static func theme(id: String, data: Data, builtIn: Bool) -> Theme? {
        guard data.count <= maxBytes, let f = try? JSONDecoder().decode(ThemeFile.self, from: data) else { return nil }
        let dark = f.appearance?.lowercased() != "light"
        var t = dark ? Theme.fallbackDark : Theme.fallbackLight
        t.id = id
        t.isDark = dark
        t.isBuiltIn = builtIn
        t.name = String((f.name?.trimmingCharacters(in: .whitespacesAndNewlines)).flatMap { $0.isEmpty ? nil : $0 } ?? id).prefix(40).description
        t.author = String((f.author ?? "").prefix(40))
        let c = f.colors
        func set(_ key: WritableKeyPath<Theme, Color>, _ hex: String?) { if let v = Color(hexString: hex) { t[keyPath: key] = v } }
        set(\.background, c?.background); set(\.surface, c?.surface); set(\.elevated, c?.elevated)
        set(\.border, c?.border); set(\.text, c?.text); set(\.textMuted, c?.textMuted); set(\.outline, c?.outline)
        set(\.selection, c?.selection); set(\.selectionText, c?.selectionText)
        set(\.selectionTextMuted, c?.selectionTextMuted); set(\.onPrimary, c?.onPrimary); set(\.onAccent, c?.onAccent)
        func grad(_ key: WritableKeyPath<Theme, [Color]>, _ hexes: [String]?) {
            guard let hexes, (1...4).contains(hexes.count) else { return }
            let colors = hexes.compactMap { Color(hexString: $0) }
            if colors.count == hexes.count { t[keyPath: key] = colors }
        }
        grad(\.primary, f.gradients?.primary); grad(\.accent, f.gradients?.accent); grad(\.highlight, f.gradients?.highlight)
        if let s = f.style {
            if let font = s.font.flatMap(Theme.FontStyle.init(rawValue:)) { t.font = font }
            if let v = s.outline, v.isFinite { t.outlineWidth = CGFloat(min(max(v, 0), 6)) }
            if let v = s.radius, v.isFinite { t.radius = CGFloat(min(max(v, 0), 24)) }
            if let v = s.shadow, v.count == 2, v.allSatisfy(\.isFinite) {
                t.shadow = CGSize(width: min(max(v[0], 0), 8), height: min(max(v[1], 0), 8))
            }
            if let v = s.shine { t.shine = v }
            if let v = s.buttons { t.simpleButtons = v.lowercased() == "simple" }
            if let v = s.dashedDividers { t.dashedDividers = v }
        }
        return t
    }
}

extension Color {
    init(hex: UInt32) { self.init(red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255, blue: Double(hex & 0xFF) / 255) }

    /// Strict "#RRGGBB"; anything else is nil.
    init?(hexString: String?) {
        guard let s = hexString, s.count == 7, s.first == "#",
              s.dropFirst().allSatisfy(\.isHexDigit), let v = UInt32(s.dropFirst(), radix: 16) else { return nil }
        self.init(hex: v)
    }
}

// MARK: - Store

@MainActor @Observable
final class ThemeStore {
    static let shared = ThemeStore()

    private(set) var themes: [Theme] = []
    private(set) var current: Theme = .fallbackDark
    private(set) var systemIsDark = true

    enum Key {
        static let themeID = "themeID"
        static let followSystem = "themeFollowsSystem"
    }

    /// Mint in dark mode, Mint Light in light mode. Picking a theme turns it off.
    var followsSystem: Bool {
        get { access(keyPath: \.followsSystem); return UserDefaults.standard.object(forKey: Key.followSystem) as? Bool ?? true }
        set { withMutation(keyPath: \.followsSystem) { UserDefaults.standard.set(newValue, forKey: Key.followSystem) }; apply() }
    }

    var selectedID: String {
        get { access(keyPath: \.selectedID); return UserDefaults.standard.string(forKey: Key.themeID) ?? Theme.defaultID }
        set { withMutation(keyPath: \.selectedID) { UserDefaults.standard.set(newValue, forKey: Key.themeID) }; apply() }
    }

    static var userFolder: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Wiklab/Themes", isDirectory: true)
    }

    private init() {}

    /// Loads themes and starts following the system appearance. Call once at launch.
    func start() {
        // Read the system setting, not NSApp's appearance: a dark theme makes the app's own appearance dark.
        systemIsDark = Self.systemDark()
        DistributedNotificationCenter.default().addObserver(forName: Notification.Name("AppleInterfaceThemeChangedNotification"), object: nil, queue: .main) { _ in
            MainActor.assumeIsolated {
                let store = ThemeStore.shared, dark = Self.systemDark()
                if dark != store.systemIsDark { store.systemIsDark = dark; store.apply() }
            }
        }
        reload()
    }

    /// Shows a theme without saving it (screenshots); nil goes back to the saved choice.
    func preview(_ theme: Theme?) { previewing = theme; apply() }
    @ObservationIgnored private var previewing: Theme?

    func select(_ theme: Theme) {
        UserDefaults.standard.set(false, forKey: Key.followSystem)
        selectedID = theme.id
    }

    /// Built-ins first, then the user's folder. A broken user file is skipped, never fatal.
    func reload() {
        var list: [Theme] = []
        if let dir = Bundle.main.url(forResource: "Themes", withExtension: nil) {
            list += Self.load(from: dir, builtIn: true)
        }
        list += Self.load(from: Self.userFolder, builtIn: false)
        if list.isEmpty { list = [.fallbackDark, .fallbackLight] }
        themes = list
        apply()
    }

    private func apply() {
        if let previewing { current = previewing; return }
        let id = followsSystem ? (systemIsDark ? Theme.defaultID : Theme.defaultLightID) : selectedID
        let next = themes.first { $0.id == id } ?? themes.first { $0.id == Theme.defaultID } ?? .fallbackDark
        if next != current { current = next }
    }

    static func load(from dir: URL, builtIn: Bool) -> [Theme] {
        let files = (try? FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: [.fileSizeKey])) ?? []
        return files.filter { $0.pathExtension.lowercased() == "json" }
            .sorted { $0.lastPathComponent < $1.lastPathComponent }
            .compactMap { url in
                let size = (try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
                guard size <= ThemeFile.maxBytes, let data = try? Data(contentsOf: url) else { return nil }
                let stem = url.deletingPathExtension().lastPathComponent
                return ThemeFile.theme(id: builtIn ? stem : "user/\(stem)", data: data, builtIn: builtIn)
            }
            .sorted { a, b in builtIn ? Self.builtInOrder(a.id) < Self.builtInOrder(b.id) : a.name < b.name }
    }

    private static func builtInOrder(_ id: String) -> Int {
        ["mint", "mint-light", "retro-cream", "grape-soda", "lemonade"].firstIndex(of: id) ?? 99
    }

    private static func systemDark() -> Bool { UserDefaults.standard.string(forKey: "AppleInterfaceStyle") == "Dark" }

    enum ImportError: LocalizedError {
        case notATheme
        var errorDescription: String? { "That file isn't a Wiklab theme. A theme is a JSON file like the ones in the themes folder." }
    }

    /// Copies a checked theme file into the user's folder and selects it.
    func importTheme(from url: URL) throws {
        let data = try Data(contentsOf: url)
        let stem = url.deletingPathExtension().lastPathComponent
        guard ThemeFile.theme(id: stem, data: data, builtIn: false) != nil else { throw ImportError.notATheme }
        try FileManager.default.createDirectory(at: Self.userFolder, withIntermediateDirectories: true)
        let dest = Self.freeURL(for: stem)
        try data.write(to: dest)
        reload()
        if let t = themes.first(where: { $0.id == "user/\(dest.deletingPathExtension().lastPathComponent)" }) { select(t) }
    }

    /// Writes an editable copy of `theme` into the user's folder and returns it.
    func makeCopy(of theme: Theme, source: Data?) throws -> URL {
        try FileManager.default.createDirectory(at: Self.userFolder, withIntermediateDirectories: true)
        let base = theme.id.replacingOccurrences(of: "user/", with: "") + "-copy"
        let dest = Self.freeURL(for: base)
        var data = source ?? Data()
        if var file = try? JSONDecoder().decode(ThemeFile.self, from: data) {
            file.name = "\(theme.name) Copy"
            file.author = NSFullUserName()
            let enc = JSONEncoder(); enc.outputFormatting = [.prettyPrinted, .sortedKeys]
            data = (try? enc.encode(file)) ?? data
        }
        try data.write(to: dest)
        reload()
        return dest
    }

    /// The JSON a theme came from, for "Make your own".
    func sourceData(for theme: Theme) -> Data? {
        let url = theme.isBuiltIn
            ? Bundle.main.url(forResource: "Themes", withExtension: nil)?.appendingPathComponent("\(theme.id).json")
            : Self.userFolder.appendingPathComponent("\(theme.id.replacingOccurrences(of: "user/", with: "")).json")
        return url.flatMap { try? Data(contentsOf: $0) }
    }

    private static func freeURL(for stem: String) -> URL {
        var url = userFolder.appendingPathComponent("\(stem).json")
        var n = 2
        while FileManager.default.fileExists(atPath: url.path) {
            url = userFolder.appendingPathComponent("\(stem)-\(n).json"); n += 1
        }
        return url
    }
}

// MARK: - Environment and window root

private struct ThemeKey: EnvironmentKey { static let defaultValue = Theme.fallbackDark }

extension EnvironmentValues {
    var wkTheme: Theme {
        get { self[ThemeKey.self] }
        set { self[ThemeKey.self] = newValue }
    }
}

/// Reads the store in its own body, so windows built once still follow theme changes.
private struct ThemeRoot<Content: View>: View {
    let content: Content
    var body: some View {
        let t = ThemeStore.shared.current
        content
            .environment(\.wkTheme, t)
            .preferredColorScheme(t.isDark ? .dark : .light)
            .tint(t.primarySolid)
    }
}

extension View {
    func wkWindowRoot() -> some View { ThemeRoot(content: self) }
    /// Draws a subtree in a given theme (the theme picker's previews).
    func wkTheme(_ t: Theme) -> some View { environment(\.wkTheme, t).environment(\.colorScheme, t.isDark ? .dark : .light) }
}

// MARK: - Colors and fills as shape styles

/// `.foregroundStyle(.wkText)`, `.fill(.wkSurface)`: resolved from the environment's theme when drawn.
struct WKColor: ShapeStyle {
    let pick: @Sendable (Theme) -> Color
    func resolve(in environment: EnvironmentValues) -> Color { pick(environment.wkTheme) }
}

extension ShapeStyle where Self == WKColor {
    static var wkBackground: WKColor { WKColor { $0.background } }
    static var wkSurface: WKColor { WKColor { $0.surface } }
    static var wkElevated: WKColor { WKColor { $0.elevated } }
    static var wkBorder: WKColor { WKColor { $0.border } }
    static var wkText: WKColor { WKColor { $0.text } }
    static var wkMuted: WKColor { WKColor { $0.textMuted } }
    static var wkOutline: WKColor { WKColor { $0.outline } }
    static var wkSelection: WKColor { WKColor { $0.selection } }
    static var wkSelectionText: WKColor { WKColor { $0.selectionText } }
    static var wkSelectionMuted: WKColor { WKColor { $0.selectionTextMuted } }
    static var wkOnPrimary: WKColor { WKColor { $0.onPrimary } }
    static var wkOnAccent: WKColor { WKColor { $0.onAccent } }
    static var wkPrimarySolid: WKColor { WKColor { $0.primarySolid } }
    static var wkAccentSolid: WKColor { WKColor { $0.accentSolid } }
}

enum WKFillRole { case primary, accent, highlight, surface, elevated }

/// A theme gradient (or flat color) as a fill.
struct WKFill: ShapeStyle {
    let role: WKFillRole
    func resolve(in environment: EnvironmentValues) -> LinearGradient {
        let t = environment.wkTheme
        let colors: [Color] = switch role {
        case .primary: t.primary
        case .accent: t.accent
        case .highlight: t.highlight
        case .surface: [t.surface]
        case .elevated: [t.elevated]
        }
        return LinearGradient(colors: colors.count == 1 ? [colors[0], colors[0]] : colors,
                              startPoint: UnitPoint(x: 0.4, y: 0), endPoint: UnitPoint(x: 0.6, y: 1))
    }
}

extension ShapeStyle where Self == WKFill {
    static var wkPrimary: WKFill { WKFill(role: .primary) }
    static var wkAccent: WKFill { WKFill(role: .accent) }
    static var wkHighlight: WKFill { WKFill(role: .highlight) }
}

// MARK: - Fonts

extension Font {
    /// Reads the current theme, so a view's body that uses these follows theme changes.
    @MainActor private static var classic: Bool { ThemeStore.shared.current.font == .classic }

    @MainActor static func wkDisplay(_ size: CGFloat) -> Font {
        classic ? .custom("Fraunces", size: size).weight(.heavy) : .system(size: size, weight: .heavy, design: .rounded)
    }
    @MainActor static func wkUI(_ size: CGFloat, _ w: Font.Weight = .regular) -> Font {
        // Rounded reads lighter, so it gets one step more weight.
        classic ? .custom("IBM Plex Sans", size: size).weight(w) : .system(size: size, weight: w == .regular ? .medium : w == .medium ? .semibold : w == .semibold ? .bold : w, design: .rounded)
    }
    static func wkMono(_ size: CGFloat, _ w: Font.Weight = .medium) -> Font { .custom("IBM Plex Mono", size: size).weight(w) }
}

// MARK: - Components

/// Two little highlight dots in the top-left corner of a filled shape.
struct Shine: View {
    @Environment(\.wkTheme) private var t
    var scale: CGFloat = 1
    var body: some View {
        if t.shine {
            ZStack(alignment: .topLeading) {
                Ellipse().fill(.white.opacity(0.6)).frame(width: 9 * scale, height: 5.5 * scale)
                    .rotationEffect(.degrees(-35)).offset(x: 6 * scale, y: 4 * scale)
                Circle().fill(.white.opacity(0.6)).frame(width: 4 * scale, height: 4 * scale).offset(x: 3.5 * scale, y: 10 * scale)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
    }
}

/// Filled card with the theme's outline and hard drop shadow. The hosting window must leave
/// `theme.shadow` of room right and below (see `chunkyShadowRoom()`).
struct ChunkyCard<Fill: ShapeStyle>: ViewModifier {
    @Environment(\.wkTheme) private var t
    var radius: CGFloat? = nil
    var fill: Fill
    var shine = false
    func body(content: Content) -> some View {
        let r = radius ?? t.radius
        content
            .background(RoundedRectangle(cornerRadius: r).fill(fill))
            .overlay { if shine { Shine() } }
            .overlay(RoundedRectangle(cornerRadius: r).strokeBorder(.wkOutline, lineWidth: t.outlineWidth))
            .clipShape(RoundedRectangle(cornerRadius: r))
            .background(RoundedRectangle(cornerRadius: r).fill(.wkOutline).offset(t.shadow))
    }
}

extension View {
    func chunkyCard<F: ShapeStyle>(radius: CGFloat? = nil, fill: F, shine: Bool = false) -> some View {
        modifier(ChunkyCard(radius: radius, fill: fill, shine: shine))
    }
    func chunkyCard(radius: CGFloat? = nil) -> some View { modifier(ChunkyCard(radius: radius, fill: WKColor.wkBackground)) }
    /// Room for the drop shadow, so it isn't clipped by the window.
    func chunkyShadowRoom() -> some View { modifier(ShadowRoom()) }
}

private struct ShadowRoom: ViewModifier {
    @Environment(\.wkTheme) private var t
    func body(content: Content) -> some View { content.padding(.trailing, t.shadow.width).padding(.bottom, t.shadow.height) }
}

struct KeyCap: View {
    enum Kind { case plain, muted, onPrimary, onSelection, accent }
    @Environment(\.wkTheme) private var t
    let text: String
    var kind: Kind = .plain
    init(_ text: String, _ kind: Kind = .plain) { self.text = text; self.kind = kind }
    var body: some View {
        let ink: Color = switch kind {
        case .plain: t.text
        case .muted: t.textMuted
        case .onPrimary: t.onPrimary
        case .onSelection: t.selectionText
        case .accent: t.onAccent
        }
        Text(text)
            .font(.wkMono(12, .semibold))
            .foregroundStyle(ink)
            .padding(.horizontal, 7).padding(.vertical, 2)
            .background(RoundedRectangle(cornerRadius: 7).fill(kind == .accent ? AnyShapeStyle(WKFill(role: .accent)) : AnyShapeStyle(t.elevated.opacity(kind == .onPrimary || kind == .onSelection ? 0 : 1))))
            .overlay(RoundedRectangle(cornerRadius: 7).strokeBorder(kind == .accent ? t.outline : ink.opacity(t.font == .classic ? 1 : 0.35), lineWidth: 2))
    }
}

struct WKDivider: View {
    @Environment(\.wkTheme) private var t
    var body: some View {
        if t.dashedDividers {
            GeometryReader { g in
                Path { p in p.move(to: CGPoint(x: 0, y: 1)); p.addLine(to: CGPoint(x: g.size.width, y: 1)) }
                    .stroke(t.outline, style: StrokeStyle(lineWidth: 2, dash: [5, 4]))
            }
            .frame(height: 2)
        } else {
            Rectangle().fill(t.border).frame(height: 1).padding(.vertical, 0.5)
        }
    }
}

struct ChunkyToggleStyle: ToggleStyle {
    @Environment(\.wkTheme) private var t
    func makeBody(configuration: Configuration) -> some View {
        Button { configuration.isOn.toggle() } label: {
            ZStack(alignment: configuration.isOn ? .trailing : .leading) {
                Capsule().fill(configuration.isOn ? AnyShapeStyle(WKFill(role: .primary)) : AnyShapeStyle(t.elevated))
                Circle().fill(t.isDark ? Color(hex: 0xFFFCE6) : .white)
                    .overlay(Circle().strokeBorder(t.outline, lineWidth: 2))
                    .frame(width: 18, height: 18).padding(.horizontal, 4)
            }
            .frame(width: 50, height: 28)
            .overlay(Capsule().strokeBorder(t.outline, lineWidth: max(2, t.outlineWidth - 1)))
            .background(Capsule().fill(t.outline).offset(y: min(t.shadow.height, 3)))
            .padding(.bottom, min(t.shadow.height, 3))
        }
        .buttonStyle(.plain)
        .accessibilityValue(configuration.isOn ? "On" : "Off")
    }
}

struct ChunkyButtonStyle: ButtonStyle {
    enum Kind { case primary, accent, highlight, plain }
    @Environment(\.wkTheme) private var t
    var kind: Kind = .primary
    var height: CGFloat = 36
    func makeBody(configuration: Configuration) -> some View {
        let ink: Color = switch kind {
        case .primary: t.onPrimary
        case .accent, .highlight: t.onAccent
        case .plain: t.text
        }
        let fill: AnyShapeStyle = switch kind {
        case .primary: AnyShapeStyle(WKFill(role: .primary))
        case .accent: AnyShapeStyle(WKFill(role: .accent))
        case .highlight: AnyShapeStyle(WKFill(role: .highlight))
        case .plain: AnyShapeStyle(t.surface)
        }
        if t.simpleButtons {
            let flat: Color = switch kind {
            case .primary: t.primarySolid
            case .accent: t.accentSolid
            case .highlight: t.highlight[t.highlight.count / 2]
            case .plain: t.elevated
            }
            configuration.label
                .font(.wkUI(14, .semibold)).foregroundStyle(ink).lineLimit(1)
                .padding(.horizontal, 16).frame(height: height)
                .background(RoundedRectangle(cornerRadius: min(t.radius, height / 3)).fill(flat))
                .opacity(configuration.isPressed ? 0.8 : 1)
        } else {
            chunky(configuration, ink: ink, fill: fill)
        }
    }

    private func chunky(_ configuration: Configuration, ink: Color, fill: AnyShapeStyle) -> some View {
        let pressed = configuration.isPressed ? 2.0 : 0
        return configuration.label
            .font(.wkUI(14, .semibold)).foregroundStyle(ink).lineLimit(1)
            .padding(.horizontal, 16).frame(height: height)
            .chunkyCard(radius: min(t.radius, height / 3), fill: fill, shine: kind != .plain)
            .offset(x: pressed * (t.shadow.width > 0 ? 1 : 0), y: pressed)
            .chunkyShadowRoom()
    }
}

/// The app mark: the primary gradient tile with the clipboard face.
struct LogoTile: View {
    @Environment(\.wkTheme) private var t
    var size: CGFloat = 30
    var body: some View {
        Image(systemName: "list.clipboard").font(.system(size: size * 0.55, weight: .bold)).foregroundStyle(t.onPrimary)
            .frame(width: size, height: size)
            .chunkyCard(radius: size * 0.3, fill: WKFill(role: .primary), shine: true)
            .accessibilityHidden(true)
    }
}

/// The icon for a clip kind, from the light or dark icon set to match the theme.
struct ClipKindIcon: View {
    let kind: ClipKind
    var size: CGFloat = 38
    var body: some View {
        Image(Self.asset(kind)).resizable().interpolation(.high).scaledToFit()
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
    static func asset(_ k: ClipKind) -> String {
        switch k {
        case .text, .richText: "ClipText"
        case .link: "ClipLink"
        case .image: "ClipImage"
        case .files: "ClipFile"
        }
    }
}
