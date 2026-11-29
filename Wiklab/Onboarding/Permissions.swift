import AppKit
import ApplicationServices

enum Permissions {
    static var isTrusted: Bool { AXIsProcessTrusted() }

    static func prompt() {
        let opts = ["AXTrustedCheckOptionPrompt": true] as CFDictionary   // == kAXTrustedCheckOptionPrompt
        _ = AXIsProcessTrustedWithOptions(opts)
    }

    static func openSettings() {
        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!)
    }
}
