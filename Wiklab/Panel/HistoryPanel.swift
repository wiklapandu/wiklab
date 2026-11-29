import AppKit
import SwiftUI

final class HistoryPanel: NSPanel {
    /// Window size including the 3 pt hard shadow. The min width keeps the five filter chips on one line.
    static let minSize = NSSize(width: 423, height: 300)
    var onClose: (() -> Void)?

    init() {
        super.init(contentRect: NSRect(origin: .zero, size: Preferences.panelSize),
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
        isMovableByWindowBackground = false   // only the header moves it (WindowDragArea)
    }

    override var canBecomeKey: Bool { true }   // lets the search field take typing
    override func resignKey() { super.resignKey(); close() } // click outside closes
    override func close() { super.close(); onClose?() }

    /// Size kept between `minSize` and the screen's visible size (min wins on a tiny screen).
    static func clamped(_ s: NSSize, to limit: NSSize) -> NSSize {
        NSSize(width: min(max(s.width, minSize.width), max(minSize.width, limit.width)),
               height: min(max(s.height, minSize.height), max(minSize.height, limit.height)))
    }
}

/// An area of the borderless panel that moves the window (header) or resizes it (footer, right edge, corner).
struct WindowDragArea: NSViewRepresentable {
    enum Mode: Equatable { case move, resize(width: Bool, height: Bool) }
    let mode: Mode

    func makeNSView(context: Context) -> NSView { DragView(mode: mode) }
    func updateNSView(_ nsView: NSView, context: Context) {}

    private final class DragView: NSView {
        let mode: Mode
        private var startMouse: NSPoint = .zero
        private var startFrame: NSRect = .zero

        init(mode: Mode) { self.mode = mode; super.init(frame: .zero) }
        required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

        override func resetCursorRects() {
            let cursor: NSCursor = switch mode {
            case .move: .openHand
            case .resize(width: true, height: false): .resizeLeftRight
            case .resize(width: false, height: true): .resizeUpDown
            default: .crosshair   // corner: macOS 14 has no public diagonal resize cursor
            }
            addCursorRect(bounds, cursor: cursor)
        }

        override func mouseDown(with event: NSEvent) {
            guard let window else { return }
            switch mode {
            case .move:
                window.performDrag(with: event)
            case .resize:
                startMouse = NSEvent.mouseLocation
                startFrame = window.frame
            }
        }

        override func mouseDragged(with event: NSEvent) {
            guard case .resize(let w, let h) = mode, let window else { return }
            let mouse = NSEvent.mouseLocation
            // Right/down makes it bigger; the top-left corner stays put.
            let wanted = NSSize(width: startFrame.width + (w ? mouse.x - startMouse.x : 0),
                                height: startFrame.height + (h ? startMouse.y - mouse.y : 0))
            let s = HistoryPanel.clamped(wanted, to: window.screen?.visibleFrame.size ?? wanted)
            window.setFrame(NSRect(x: startFrame.minX, y: startFrame.maxY - s.height, width: s.width, height: s.height), display: true)
        }

        override func mouseUp(with event: NSEvent) {
            if case .resize = mode, let window { Preferences.panelSize = window.frame.size }
        }
    }
}
