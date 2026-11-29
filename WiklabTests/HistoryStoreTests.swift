import SwiftData
import XCTest
@testable import Wiklab

@MainActor
final class HistoryStoreTests: XCTestCase {
    var container: ModelContainer!   // must outlive the store's context
    var store: HistoryStore!
    var imageDir: URL!

    override func setUp() async throws {
        container = try ModelContainer(for: ClipItem.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        store = HistoryStore(context: container.mainContext)
        imageDir = FileManager.default.temporaryDirectory.appendingPathComponent("wiklab-test-\(UUID())")
        ImageStore.directory = imageDir
        UserDefaults.standard.set(200, forKey: Preferences.Key.maxItems)
    }
    override func tearDown() async throws {
        try? FileManager.default.removeItem(at: imageDir)
        UserDefaults.standard.removeObject(forKey: Preferences.Key.maxItems)
    }

    private func text(_ s: String, app: String? = nil) -> CapturedClip {
        CapturedClip(kind: .text, text: s, fileURLs: [], sourceAppName: app, contentHash: CapturedClip.hash(.text, Data(s.utf8)))
    }
    private func image(_ s: String) -> CapturedClip {
        CapturedClip(kind: .image, imagePNG: Data(s.utf8), fileURLs: [], contentHash: CapturedClip.hash(.image, Data(s.utf8)))
    }

    func testDedupeMovesToTop() {
        store.add(text("a"), isCut: false); store.add(text("b"), isCut: false); store.add(text("a"), isCut: false)
        XCTAssertEqual(store.items(query: "").compactMap(\.text), ["a", "b"])
    }

    func testTrimDropsOldestAndItsImage() throws {
        UserDefaults.standard.set(2, forKey: Preferences.Key.maxItems)
        store.add(image("one"), isCut: false)
        let name = try XCTUnwrap(store.items(query: "").first?.imageFileName)
        store.add(text("b"), isCut: false); store.add(text("c"), isCut: false)
        XCTAssertEqual(store.items(query: "").compactMap(\.text), ["c", "b"])
        XCTAssertFalse(FileManager.default.fileExists(atPath: ImageStore.url(for: name).path))
    }

    func testSearchAndKindFilter() {
        store.add(text("Hello World", app: "Notes"), isCut: false)
        store.add(image("img"), isCut: false)
        XCTAssertEqual(store.items(query: "hello").count, 1)
        XCTAssertEqual(store.items(query: "notes").count, 1)
        XCTAssertEqual(store.items(query: "", kinds: [.image]).count, 1)
        XCTAssertEqual(store.items(query: "zzz").count, 0)
    }

    func testCutFlagAndTouch() {
        store.add(text("a"), isCut: true); store.add(text("b"), isCut: false)
        let a = store.items(query: "a").first!
        XCTAssertTrue(a.isCut)
        store.touch(a)
        XCTAssertEqual(store.items(query: "").first?.text, "a")
    }

    func testDeleteAndClearAll() throws {
        store.add(image("x"), isCut: false); store.add(text("a"), isCut: false)
        let name = try XCTUnwrap(store.items(query: "", kinds: [.image]).first?.imageFileName)
        store.delete(store.items(query: "a").first!)
        XCTAssertEqual(store.count, 1)
        store.clearAll()
        XCTAssertEqual(store.count, 0)
        XCTAssertFalse(FileManager.default.fileExists(atPath: ImageStore.url(for: name).path))
    }

    func testClearAllRemovesOrphanImages() throws {
        let orphan = try ImageStore.save(Data("orphan".utf8))   // a file no row points to
        store.add(text("a"), isCut: false)
        store.clearAll()
        XCTAssertFalse(FileManager.default.fileExists(atPath: ImageStore.url(for: orphan).path))
    }

    func testRecentIsNewestFirstAndLimited() {
        for s in ["a", "b", "c"] { store.add(text(s), isCut: false) }
        XCTAssertEqual(store.recent(2).compactMap(\.text), ["c", "b"])
    }

    func testTrimAfterLoweringMax() {
        for s in ["a", "b", "c"] { store.add(text(s), isCut: false) }
        UserDefaults.standard.set(1, forKey: Preferences.Key.maxItems)
        store.trim()
        XCTAssertEqual(store.count, 1)
    }
}
