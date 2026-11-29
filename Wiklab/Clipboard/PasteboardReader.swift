import AppKit

enum PasteboardReader {
    static let maxImageBytes = 20 * 1024 * 1024
    static let maxTextBytes = 1_000_000

    static func read(_ pb: NSPasteboard, source: NSRunningApplication?) -> CapturedClip? {
        let id = source?.bundleIdentifier, name = source?.localizedName

        // 1. Files first: a Finder copy also puts names as text and an icon as an image.
        if let urls = pb.readObjects(forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true]) as? [URL], !urls.isEmpty {
            let strings = urls.map(\.absoluteString)
            return CapturedClip(kind: .files, text: urls.map(\.lastPathComponent).joined(separator: "\n"),
                                fileURLs: urls, sourceBundleID: id, sourceAppName: name,
                                contentHash: CapturedClip.hash(.files, Data(strings.joined(separator: "\n").utf8)))
        }

        // 2. Image (TIFF is converted to PNG).
        if let png = pngData(pb) {
            guard png.count <= maxImageBytes else { return nil }
            return CapturedClip(kind: .image, imagePNG: png, fileURLs: [], sourceBundleID: id, sourceAppName: name,
                                contentHash: CapturedClip.hash(.image, png))
        }

        // 3. Rich text.
        if let rtf = pb.data(forType: .rtf), let plain = pb.string(forType: .string) {
            return CapturedClip(kind: .richText, text: cap(plain), rtf: rtf, fileURLs: [], sourceBundleID: id, sourceAppName: name,
                                contentHash: CapturedClip.hash(.richText, rtf))
        }

        // 4. Text / link.
        guard let raw = pb.string(forType: .string) else { return nil }
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return nil }
        if isLink(trimmed) {
            return CapturedClip(kind: .link, text: trimmed, fileURLs: [], sourceBundleID: id, sourceAppName: name,
                                contentHash: CapturedClip.hash(.link, Data(trimmed.utf8)))
        }
        let text = cap(raw)
        return CapturedClip(kind: .text, text: text, fileURLs: [], sourceBundleID: id, sourceAppName: name,
                            contentHash: CapturedClip.hash(.text, Data(text.utf8)))
    }

    private static func pngData(_ pb: NSPasteboard) -> Data? {
        if let png = pb.data(forType: .png) { return png }
        guard let tiff = pb.data(forType: .tiff) else { return nil }
        return NSBitmapImageRep(data: tiff)?.representation(using: .png, properties: [:])
    }

    private static func isLink(_ s: String) -> Bool {
        guard !s.contains(where: \.isWhitespace), let url = URL(string: s) else { return false }
        return url.scheme == "http" || url.scheme == "https"
    }

    private static func cap(_ s: String) -> String {
        s.utf8.count <= maxTextBytes ? s : String(decoding: Data(s.utf8.prefix(maxTextBytes)), as: UTF8.self)
    }
}
