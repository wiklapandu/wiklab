import ApplicationServices

enum FocusInspector {
    /// Setting the timeout on the system-wide element sets it for every AX call. It runs inside the key tap,
    /// so a busy Finder must not block typing (the default is about 6 s). A timeout counts as "not editing".
    private static let system: AXUIElement = {
        let e = AXUIElementCreateSystemWide()
        AXUIElementSetMessagingTimeout(e, 0.05)
        return e
    }()

    /// true when the focused UI element is a text field or text area (e.g. Finder rename box or search field)
    static func isEditingText() -> Bool {
        var focused: CFTypeRef?
        guard AXUIElementCopyAttributeValue(system, kAXFocusedUIElementAttribute as CFString, &focused) == .success,
              let element = focused else { return false }
        var role: CFTypeRef?
        AXUIElementCopyAttributeValue(element as! AXUIElement, kAXRoleAttribute as CFString, &role)
        let r = role as? String
        return r == kAXTextFieldRole || r == kAXTextAreaRole || r == "AXSearchField"
    }
}
