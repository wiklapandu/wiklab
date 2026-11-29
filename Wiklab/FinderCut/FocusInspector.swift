import ApplicationServices

enum FocusInspector {
    /// true when the focused UI element is a text field or text area (e.g. Finder rename box or search field)
    static func isEditingText() -> Bool {
        let system = AXUIElementCreateSystemWide()
        var focused: CFTypeRef?
        guard AXUIElementCopyAttributeValue(system, kAXFocusedUIElementAttribute as CFString, &focused) == .success,
              let element = focused else { return false }
        var role: CFTypeRef?
        AXUIElementCopyAttributeValue(element as! AXUIElement, kAXRoleAttribute as CFString, &role)
        let r = role as? String
        return r == kAXTextFieldRole || r == kAXTextAreaRole || r == "AXSearchField"
    }
}
