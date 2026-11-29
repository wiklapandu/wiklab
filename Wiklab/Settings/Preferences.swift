import Foundation

enum Preferences {
    enum Key {
        static let maxItems = "maxItems"
        static let finderCutEnabled = "finderCutEnabled"
        static let isPaused = "isPaused"
        static let ignoredBundleIDs = "ignoredBundleIDs"
        static let hasSeenOnboarding = "hasSeenOnboarding"
    }

    static let defaultIgnored = "com.1password.1password\ncom.apple.keychainaccess"
    static let maxItemsChoices = [50, 200, 500, 1000]

    static func registerDefaults() {
        UserDefaults.standard.register(defaults: [
            Key.maxItems: 200,
            Key.finderCutEnabled: true,
            Key.isPaused: false,
            Key.ignoredBundleIDs: defaultIgnored,
            Key.hasSeenOnboarding: false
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

    static func parseIgnored(_ raw: String) -> [String] {
        raw.split(separator: "\n").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
    }
}
