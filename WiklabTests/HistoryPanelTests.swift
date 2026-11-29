import XCTest
@testable import Wiklab

final class HistoryPanelTests: XCTestCase {
    func testSizeIsClampedToMinAndScreen() {
        let min = HistoryPanel.minSize, screen = NSSize(width: 1400, height: 900)
        XCTAssertEqual(HistoryPanel.clamped(NSSize(width: 100, height: 100), to: screen), min)
        XCTAssertEqual(HistoryPanel.clamped(NSSize(width: 600, height: 500), to: screen), NSSize(width: 600, height: 500))
        XCTAssertEqual(HistoryPanel.clamped(NSSize(width: 3000, height: 2000), to: screen), screen)
        XCTAssertEqual(HistoryPanel.clamped(NSSize(width: 600, height: 500), to: NSSize(width: 200, height: 200)), min)   // tiny screen: min wins
    }
}
