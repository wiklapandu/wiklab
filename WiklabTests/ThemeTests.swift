import SwiftUI
import XCTest
@testable import Wiklab

final class ThemeTests: XCTestCase {
    func testHexIsStrict() {
        XCTAssertNotNil(Color(hexString: "#65D6C0"))
        for bad in ["65D6C0", "#65D6C", "#65D6C0FF", "#GGGGGG", "", nil] as [String?] {
            XCTAssertNil(Color(hexString: bad), "\(bad ?? "nil")")
        }
    }

    func testMissingAndBadKeysFallBack() throws {
        let json = #"{"name":"Tiny","appearance":"light","colors":{"background":"#FF0000","text":"red"},"style":{"outline":99}}"#
        let t = try XCTUnwrap(ThemeFile.theme(id: "tiny", data: Data(json.utf8), builtIn: false))
        XCTAssertEqual(t.name, "Tiny")
        XCTAssertFalse(t.isDark)
        XCTAssertEqual(t.background, Color(hex: 0xFF0000))
        XCTAssertEqual(t.text, Theme.fallbackLight.text)        // "red" isn't hex
        XCTAssertEqual(t.surface, Theme.fallbackLight.surface)  // missing
        XCTAssertEqual(t.outlineWidth, 6)                       // clamped
    }

    func testRejectsNonThemesAndHugeFiles() {
        XCTAssertNil(ThemeFile.theme(id: "x", data: Data("not json".utf8), builtIn: false))
        XCTAssertNil(ThemeFile.theme(id: "x", data: Data("[1,2]".utf8), builtIn: false))
        let huge = Data(("{\"name\":\"" + String(repeating: "a", count: ThemeFile.maxBytes) + "\"}").utf8)
        XCTAssertNil(ThemeFile.theme(id: "x", data: huge, builtIn: false))
    }

    /// Every shipped theme sets every key, so none silently borrows Mint's colors.
    func testBuiltInThemesAreComplete() throws {
        let dir = try XCTUnwrap(Bundle.main.url(forResource: "Themes", withExtension: nil))
        let urls = try FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil)
        XCTAssertEqual(urls.count, 5)
        for url in urls {
            let f = try JSONDecoder().decode(ThemeFile.self, from: Data(contentsOf: url))
            let c = try XCTUnwrap(f.colors), g = try XCTUnwrap(f.gradients)
            let hexes = [c.background, c.surface, c.elevated, c.border, c.text, c.textMuted, c.outline,
                         c.selection, c.selectionText, c.selectionTextMuted, c.onPrimary, c.onAccent]
            XCTAssertTrue(hexes.allSatisfy { Color(hexString: $0) != nil }, url.lastPathComponent)
            for grad in [g.primary, g.accent, g.highlight] {
                XCTAssertTrue((grad ?? []).allSatisfy { Color(hexString: $0) != nil } && grad?.isEmpty == false, url.lastPathComponent)
            }
        }
        XCTAssertEqual(ThemeStore.load(from: dir, builtIn: true).map(\.id), ["mint", "mint-light", "retro-cream", "grape-soda", "lemonade"])
    }
}
