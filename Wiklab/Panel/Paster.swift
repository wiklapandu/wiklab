import AppKit

@MainActor
enum Paster {
    nonisolated static let internalType = NSPasteboard.PasteboardType("app.wiklab.internal")
    nonisolated static let syntheticTag: Int64 = 0x57494B4C  // "WIKL"; KeyTap ignores events carrying this tag

    static func write(_ item: ClipItem) {
        let pb = NSPasteboard.general
        pb.clearContents()
        switch item.kind {
        case .files:
            pb.writeObjects(item.fileURLStrings.compactMap(URL.init(string:)).map { $0 as NSURL })
        case .image:
            if let name = item.imageFileName, let data = try? Data(contentsOf: ImageStore.url(for: name)) {
                pb.setData(data, forType: .png)
                if let tiff = NSImage(data: data)?.tiffRepresentation { pb.setData(tiff, forType: .tiff) }
            }
        case .richText:
            if let rtf = item.rtf { pb.setData(rtf, forType: .rtf) }
            pb.setString(item.text ?? "", forType: .string)
        case .text, .link:
            pb.setString(item.text ?? "", forType: .string)
        }
        pb.setData(Data(), forType: internalType)   // so PasteboardWatcher skips our own write
    }

    /// Writes the clip, then presses ⌘V in `app`. Without Accessibility it only copies.
    static func paste(_ item: ClipItem, into app: NSRunningApplication?, store: HistoryStore, delay: TimeInterval = 0.08) {
        write(item)
        store.touch(item)
        app?.activate()
        guard Permissions.isTrusted else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) { sendCommandV() }
    }

    static func sendCommandV() {
        let src = CGEventSource(stateID: .combinedSessionState)
        for down in [true, false] {
            let e = CGEvent(keyboardEventSource: src, virtualKey: 9 /* kVK_ANSI_V */, keyDown: down)
            e?.flags = .maskCommand
            e?.setIntegerValueField(.eventSourceUserData, value: syntheticTag)
            e?.post(tap: .cgAnnotatedSessionEventTap)
        }
    }
}
