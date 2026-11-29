import Foundation

enum Preferences {
    enum Key {
        static let maxItems = "maxItems"
        static let finderCutEnabled = "finderCutEnabled"
        static let isPaused = "isPaused"
        static let ignoredBundleIDs = "ignoredBundleIDs"
        static let hasSeenOnboarding = "hasSeenOnboarding"
        static let panelWidth = "panelWidth"
        static let panelHeight = "panelHeight"
    }

    static let defaultIgnored = "com.1password.1password\ncom.agilebits.onepassword7\ncom.apple.Passwords\ncom.apple.keychainaccess"
    static let maxItemsChoices = [50, 200, 500, 1000]
    /// "Buy me a coffee" donation page (Saweria).
    static let supportURL = URL(string: "https://saweria.co/wiklapandu")!
    /// Saweria top-supporters widget, shown in Settings › Support.
    static let leaderboardURL = URL(string: "https://saweria.co/widgets/leaderboard?streamKey=68588d5cd941fff933a79489a4de867d")!

    static func registerDefaults() {
        UserDefaults.standard.register(defaults: [
            Key.maxItems: 200,
            Key.finderCutEnabled: true,
            Key.isPaused: false,
            Key.ignoredBundleIDs: defaultIgnored,
            Key.hasSeenOnboarding: false,
            Key.panelWidth: 483.0,      // 480 card + 3 pt shadow
            Key.panelHeight: 463.0      // 460 card + 3 pt shadow; the user can resize both
        ])
    }

    static var maxItems: Int {
        let v = UserDefaults.standard.integer(forKey: Key.maxItems)
        return v > 0 ? v : 200
    }
    static var finderCutEnabled: Bool { UserDefaults.standard.object(forKey: Key.finderCutEnabled) as? Bool ?? true }
    static var isPaused: Bool { UserDefaults.standard.bool(forKey: Key.isPaused) }
    static var ignoredBundleIDs: Set<String> {
        Set(parseIgnored(UserDefaults.standard.string(forKey: Key.ignoredBundleIDs) ?? defaultIgnored))
    }
    static var hasSeenOnboarding: Bool {
        get { UserDefaults.standard.bool(forKey: Key.hasSeenOnboarding) }
        set { UserDefaults.standard.set(newValue, forKey: Key.hasSeenOnboarding) }
    }

    /// History panel window size, as the user last left it.
    static var panelSize: CGSize {
        get { CGSize(width: UserDefaults.standard.double(forKey: Key.panelWidth),
                     height: UserDefaults.standard.double(forKey: Key.panelHeight)) }
        set {
            UserDefaults.standard.set(Double(newValue.width), forKey: Key.panelWidth)
            UserDefaults.standard.set(Double(newValue.height), forKey: Key.panelHeight)
        }
    }

    static func parseIgnored(_ raw: String) -> [String] {
        raw.split(separator: "\n").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
    }
}
