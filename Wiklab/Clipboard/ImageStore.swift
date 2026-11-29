import Foundation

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

    static func deleteAll() {
        try? FileManager.default.removeItem(at: directory)
    }
}
