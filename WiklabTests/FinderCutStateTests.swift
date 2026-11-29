import XCTest
@testable import Wiklab

final class FinderCutStateTests: XCTestCase {
    let t0 = Date(timeIntervalSince1970: 1000)
    var s = FinderCutState()

    func key(_ k: FinderCutState.Key, count: Int, at: TimeInterval = 0, finder: Bool = true, editing: Bool = false) -> FinderCutState.Action {
        s.handle(k, finderIsFront: finder, editingText: editing, changeCount: count, now: t0.addingTimeInterval(at))
    }

    func testCutThenPasteMoves() {
        XCTAssertEqual(key(.cmdX, count: 10), .rewriteToCopy)
        s.pasteboardChanged(to: 11, now: t0.addingTimeInterval(0.2))
        XCTAssertEqual(key(.cmdV, count: 11, at: 5), .rewriteToMove)
        XCTAssertFalse(s.isCutPending)
    }

    func testNewCopyAfterCutCancels() {
        _ = key(.cmdX, count: 10)
        s.pasteboardChanged(to: 11, now: t0.addingTimeInterval(0.2))
        s.pasteboardChanged(to: 12, now: t0.addingTimeInterval(3))
        XCTAssertEqual(key(.cmdV, count: 12, at: 4), .passThrough)
    }

    func testCutWithNothingSelectedTimesOut() {
        _ = key(.cmdX, count: 10)
        s.pasteboardChanged(to: 11, now: t0.addingTimeInterval(1.5))
        XCTAssertEqual(key(.cmdV, count: 11, at: 2), .passThrough)
    }

    func testCopyAfterCutGoesIdle() {
        _ = key(.cmdX, count: 10)
        s.pasteboardChanged(to: 11, now: t0.addingTimeInterval(0.2))
        XCTAssertEqual(key(.cmdC, count: 11, at: 1), .passThrough)
        XCTAssertEqual(s.phase, .idle)
        XCTAssertEqual(key(.cmdV, count: 11, at: 2), .passThrough)
    }

    func testEscapeCancels() {
        _ = key(.cmdX, count: 10)
        s.pasteboardChanged(to: 11, now: t0.addingTimeInterval(0.2))
        XCTAssertEqual(key(.escape, count: 11, at: 1), .passThrough)
        XCTAssertEqual(s.phase, .idle)
    }

    func testNotFinderPassesEverythingAndKeepsPhase() {
        for k in [FinderCutState.Key.cmdX, .cmdC, .cmdV, .escape, .other] {
            XCTAssertEqual(key(k, count: 1, finder: false), .passThrough)
        }
        XCTAssertEqual(s.phase, .idle)
    }

    func testEditingTextPassesCutThrough() {
        XCTAssertEqual(key(.cmdX, count: 1, editing: true), .passThrough)
        XCTAssertEqual(s.phase, .idle)
    }

    func testPasteWithoutCutPassesThrough() { XCTAssertEqual(key(.cmdV, count: 1), .passThrough) }

    func testPasteBeforeWatcherNoticedStillMoves() {
        _ = key(.cmdX, count: 10)
        XCTAssertEqual(key(.cmdV, count: 11, at: 0.3), .rewriteToMove)
    }
}
