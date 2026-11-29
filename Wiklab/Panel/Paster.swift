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
                let pbItem = NSPasteboardItem()
                pbItem.setData(data, forType: .png)
                TIFFProvider.current = TIFFProvider(png: data)   // the item does not retain its provider
                pbItem.setDataProvider(TIFFProvider.current!, forTypes: [.tiff])
                pb.writeObjects([pbItem])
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
        if app?.isTerminated == true { return }   // the target quit: don't type ⌘V into some other app
        app?.activate()
        guard Permissions.isTrusted else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) { sendCommandV() }
    }

    static func sendCommandV() {
        for e in keyPress(9 /* kVK_ANSI_V */, flags: .maskCommand) { e.post(tap: .cgAnnotatedSessionEventTap) }
    }

    /// A tagged key-down + key-up pair. Fresh events carry the right characters for the new key, which a
    /// keycode rewrite of an existing event does not.
    nonisolated static func keyPress(_ keyCode: CGKeyCode, flags: CGEventFlags) -> [CGEvent] {
        let src = CGEventSource(stateID: .combinedSessionState)
        return [true, false].compactMap { down in
            let e = CGEvent(keyboardEventSource: src, virtualKey: keyCode, keyDown: down)
            e?.flags = flags
            e?.setIntegerValueField(.eventSourceUserData, value: syntheticTag)
            return e
        }
    }
}

/// Builds the TIFF only if an app asks for it. Most apps read the PNG.
private final class TIFFProvider: NSObject, NSPasteboardItemDataProvider {
    @MainActor static var current: TIFFProvider?
    let png: Data
    init(png: Data) { self.png = png }

    func pasteboard(_ pasteboard: NSPasteboard?, item: NSPasteboardItem, provideDataForType type: NSPasteboard.PasteboardType) {
        if let tiff = NSImage(data: png)?.tiffRepresentation { item.setData(tiff, forType: .tiff) }
    }
}
