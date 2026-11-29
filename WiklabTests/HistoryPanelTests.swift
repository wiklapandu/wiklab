import SwiftData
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

    @MainActor
    func testDeleteKeepsSelectionInRangeAndClearAllEmpties() throws {
        let container = try ModelContainer(for: ClipItem.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        let store = HistoryStore(context: container.mainContext)
        for t in ["a", "b"] {
            store.add(CapturedClip(kind: .text, text: t, fileURLs: [], contentHash: CapturedClip.hash(.text, Data(t.utf8))), isCut: false)
        }
        let vm = HistoryViewModel(store: store)
        vm.reset()
        vm.move(1, count: vm.items.count)               // select the last row
        vm.delete(vm.items[1])
        XCTAssertEqual(vm.items.compactMap(\.text), ["b"])
        XCTAssertEqual(vm.selectedIndex, 0)
        vm.confirmingClear = true
        vm.clearAll()
        XCTAssertTrue(vm.items.isEmpty)
        XCTAssertFalse(vm.confirmingClear)
    }

    @MainActor
    func testRewritingSameQueryKeepsSelection() throws {
        let container = try ModelContainer(for: ClipItem.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        let store = HistoryStore(context: container.mainContext)
        for t in ["a", "b"] {
            store.add(CapturedClip(kind: .text, text: t, fileURLs: [], contentHash: CapturedClip.hash(.text, Data(t.utf8))), isCut: false)
        }
        let vm = HistoryViewModel(store: store)
        vm.reset()
        vm.selectedIndex = 1
        vm.query = vm.query        // what the focused search field does
        XCTAssertEqual(vm.selectedIndex, 1)
        vm.query = "a"
        XCTAssertEqual(vm.selectedIndex, 0)
    }
}
