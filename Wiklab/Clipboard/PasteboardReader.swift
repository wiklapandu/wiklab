import AppKit

enum PasteboardReader {
    static let maxImageBytes = 20 * 1024 * 1024
    static let maxRawTIFFBytes = 10 * maxImageBytes   // bounds memory before conversion; TIFF is uncompressed
    static let maxTextBytes = 1_000_000
    static let maxRTFBytes = 5_000_000                 // larger RTF falls back to plain text

    /// What `capture` found: a finished clip, or image work that is heavy and may run off the main thread.
    enum Capture {
        case ready(CapturedClip)
        case pending(@Sendable () -> CapturedClip?)
    }

    /// Synchronous read, used by tests. The watcher uses `capture` to keep image work off the main thread.
    static func read(_ pb: NSPasteboard, source: NSRunningApplication?) -> CapturedClip? {
        switch capture(pb, source: source) {
        case .ready(let c): c
        case .pending(let finish): finish()
        case nil: nil
        }
    }

    /// Reads the pasteboard on the calling thread. Only cheap work happens here.
    static func capture(_ pb: NSPasteboard, source: NSRunningApplication?) -> Capture? {
        let id = source?.bundleIdentifier, name = source?.localizedName

        // 1. Files first: a Finder copy also puts names as text and an icon as an image.
        if let urls = pb.readObjects(forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true]) as? [URL], !urls.isEmpty {
            let strings = urls.map(\.absoluteString)
            return .ready(CapturedClip(kind: .files, text: urls.map(\.lastPathComponent).joined(separator: "\n"),
                                       fileURLs: urls, sourceBundleID: id, sourceAppName: name,
                                       contentHash: CapturedClip.hash(.files, Data(strings.joined(separator: "\n").utf8))))
        }

        // 2. Image. Size checks happen before any conversion; conversion + hashing are deferred.
        if let png = pb.data(forType: .png) {
            guard png.count <= maxImageBytes else { return nil }
            return .pending { image(png, id, name) }
        }
        if let tiff = pb.data(forType: .tiff) {
            guard tiff.count <= maxRawTIFFBytes else { return nil }
            return .pending {
                guard let png = NSBitmapImageRep(data: tiff)?.representation(using: .png, properties: [:]),
                      png.count <= maxImageBytes else { return nil }
                return image(png, id, name)
            }
        }

        // 3. Rich text (too-large RTF is kept as plain text).
        if let rtf = pb.data(forType: .rtf), rtf.count <= maxRTFBytes, let plain = pb.string(forType: .string) {
            return .ready(CapturedClip(kind: .richText, text: cap(plain), rtf: rtf, fileURLs: [], sourceBundleID: id, sourceAppName: name,
                                       contentHash: CapturedClip.hash(.richText, rtf)))
        }

        // 4. Text / link.
        guard let raw = pb.string(forType: .string) else { return nil }
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return nil }
        if isLink(trimmed) {
            return .ready(CapturedClip(kind: .link, text: trimmed, fileURLs: [], sourceBundleID: id, sourceAppName: name,
                                       contentHash: CapturedClip.hash(.link, Data(trimmed.utf8))))
        }
        let text = cap(raw)
        return .ready(CapturedClip(kind: .text, text: text, fileURLs: [], sourceBundleID: id, sourceAppName: name,
                                   contentHash: CapturedClip.hash(.text, Data(text.utf8))))
    }

    private static func image(_ png: Data, _ id: String?, _ name: String?) -> CapturedClip {
        CapturedClip(kind: .image, imagePNG: png, fileURLs: [], sourceBundleID: id, sourceAppName: name,
                     contentHash: CapturedClip.hash(.image, png))
    }

    private static func isLink(_ s: String) -> Bool {
        guard !s.contains(where: \.isWhitespace), let url = URL(string: s) else { return false }
        return url.scheme == "http" || url.scheme == "https"
    }

    /// First `maxTextBytes` of UTF-8, cut on a character boundary.
    static func cap(_ s: String) -> String {
        guard s.utf8.count > maxTextBytes else { return s }
        var end = s.utf8.index(s.utf8.startIndex, offsetBy: maxTextBytes)
        while end.samePosition(in: s) == nil { end = s.utf8.index(before: end) }
        return String(s[..<end])
    }
}
