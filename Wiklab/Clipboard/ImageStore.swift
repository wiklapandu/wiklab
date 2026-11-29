import AppKit
import ImageIO

enum ImageStore {
    /// Overridable so tests can use a temp folder.
    static var directory: URL = FileManager.default
        .urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        .appendingPathComponent("Wiklab/images", isDirectory: true)

    static func save(_ png: Data) throws -> String {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let name = "\(UUID().uuidString).png"
        try png.write(to: directory.appendingPathComponent(name))
        return name
    }

    static func url(for name: String) -> URL { directory.appendingPathComponent(name) }

    static func delete(_ name: String) {
        try? FileManager.default.removeItem(at: url(for: name))   // "not found" is fine
    }

    /// A downscaled copy decoded off the main thread, instead of the full PNG (up to 20 MB).
    /// `maxPoints` is the longest side in points; pixels are 2x for Retina.
    static func thumbnail(_ name: String, maxPoints: CGFloat) async -> NSImage? {
        let url = url(for: name)
        let cg = await Task.detached(priority: .utility) { () -> CGImage? in
            guard let src = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
            let opts: [CFString: Any] = [kCGImageSourceCreateThumbnailFromImageAlways: true,
                                         kCGImageSourceThumbnailMaxPixelSize: maxPoints * 2,
                                         kCGImageSourceCreateThumbnailWithTransform: true]
            return CGImageSourceCreateThumbnailAtIndex(src, 0, opts as CFDictionary)
        }.value
        return cg.map { NSImage(cgImage: $0, size: NSSize(width: CGFloat($0.width) / 2, height: CGFloat($0.height) / 2)) }
    }

    static func deleteAll() {
        try? FileManager.default.removeItem(at: directory)
    }
}
