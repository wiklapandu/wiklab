import AppKit

final class HistoryPanel: NSPanel {
    var onClose: (() -> Void)?

    init() {
        super.init(contentRect: NSRect(x: 0, y: 0, width: 488, height: 608), // 480×600 + 8 pt hard shadow
                   styleMask: [.nonactivatingPanel, .borderless, .fullSizeContentView],
                   backing: .buffered, defer: false)
        isFloatingPanel = true
        level = .floating
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false              // the design draws its own hard shadow
        isMovableByWindowBackground = false
    }

    override var canBecomeKey: Bool { true }   // lets the search field take typing
    override func resignKey() { super.resignKey(); close() } // click outside closes
    override func close() { super.close(); onClose?() }
}
