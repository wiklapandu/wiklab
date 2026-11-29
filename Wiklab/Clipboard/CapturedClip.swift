import CryptoKit
import Foundation

/// A value read from the pasteboard, not yet saved.
struct CapturedClip: Equatable {
    var kind: ClipKind
    var text: String?          // plain text, link string, or file names joined by "\n" for display
    var rtf: Data?             // only for .richText
    var imagePNG: Data?        // only for .image
    var fileURLs: [URL]        // only for .files (empty otherwise)
    var sourceBundleID: String?
    var sourceAppName: String?
    var contentHash: String    // SHA-256 hex of kind + content

    static func hash(_ kind: ClipKind, _ content: Data) -> String {
        var h = SHA256()
        h.update(data: Data(kind.rawValue.utf8))
        h.update(data: content)
        return h.finalize().map { String(format: "%02x", $0) }.joined()
    }
}
