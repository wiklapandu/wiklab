import Foundation
import SwiftData

@Model
final class ClipItem {
    var id: UUID
    var createdAt: Date            // updated when the same content is copied again
    var kindRaw: String            // ClipKind.rawValue (SwiftData stores enums poorly)
    var text: String?
    var rtf: Data?
    var imageFileName: String?     // "<uuid>.png" inside ImageStore folder; never store image bytes here
    var fileURLStrings: [String]
    var sourceBundleID: String?
    var sourceAppName: String?
    var contentHash: String
    var isCut: Bool                // true when created by Finder ⌘X

    var kind: ClipKind { ClipKind(rawValue: kindRaw) ?? .text }

    init(from c: CapturedClip, imageFileName: String?, isCut: Bool) {
        id = UUID()
        createdAt = .now
        kindRaw = c.kind.rawValue
        text = c.text
        rtf = c.rtf
        self.imageFileName = imageFileName
        fileURLStrings = c.fileURLs.map(\.absoluteString)
        sourceBundleID = c.sourceBundleID
        sourceAppName = c.sourceAppName
        contentHash = c.contentHash
        self.isCut = isCut
    }

    /// One-line label for lists.
    var displayTitle: String {
        switch kind {
        case .image: return "Image"
        case .files: return (text ?? "").replacingOccurrences(of: "\n", with: ", ")
        default: return (text ?? "").replacingOccurrences(of: "\n", with: " ")
        }
    }
}
