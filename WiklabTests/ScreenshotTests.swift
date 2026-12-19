import AppKit
import SwiftData
import SwiftUI
import XCTest
@testable import Wiklab

/// Renders the README screenshots and demo video frames with made-up clips (never the real history).
/// Skipped in normal test runs; `scripts/readme-media.sh` runs it with TEST_RUNNER_WIKLAB_SCREENSHOTS=<dir>.
@MainActor
final class ScreenshotTests: XCTestCase {
    private var container: ModelContainer!
    private var vm: HistoryViewModel!
    private var out: URL!

    override func setUp() async throws {
        guard let dir = ProcessInfo.processInfo.environment["WIKLAB_SCREENSHOTS"] else {
            throw XCTSkip("Set TEST_RUNNER_WIKLAB_SCREENSHOTS=<dir> to render README media")
        }
        out = URL(fileURLWithPath: dir, isDirectory: true)
        try FileManager.default.createDirectory(at: out.appendingPathComponent("frames"), withIntermediateDirectories: true)
        ImageStore.directory = FileManager.default.temporaryDirectory.appendingPathComponent("wiklab-shots-\(UUID())")
        UserDefaults.standard.set(200, forKey: Preferences.Key.maxItems)
        container = try ModelContainer(for: ClipItem.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        let store = HistoryStore(context: container.mainContext)
        addSampleClips(to: store)
        vm = HistoryViewModel(store: store)
        vm.reset()
    }

    override func tearDown() async throws {
        if let dir = ImageStore.directory as URL? { try? FileManager.default.removeItem(at: dir) }
    }

    /// The history panel and Themes tab in every built-in theme, without touching the saved choice.
    func testThemeScreenshots() throws {
        let store = ThemeStore.shared
        defer { store.preview(nil) }
        for t in store.themes where t.isBuiltIn {
            store.preview(t)
            try shoot(panel, "theme-\(t.id)-panel")
            try shoot(SettingsView(tab: .themes), "theme-\(t.id)-settings")
        }
    }

    func testScreenshots() throws {
        try shoot(panel, "history-panel")
        vm.selectedIndex = 1
        try shoot(panel, "image-preview")
        vm.query = "git"
        try shoot(panel, "search")
        vm.query = ""
        vm.confirmingClear = true
        try shoot(panel, "clear-history")
        vm.confirmingClear = false
        try shoot(CutHUDView(names: ["PLAN.md", "wiklab-icon.png", "Invoice-Nov.pdf"]), "finder-cut")
        try shoot(SettingsView(tab: .general), "settings")
        try shoot(SettingsView(tab: .support), "support", settle: 4)
        try shoot(OnboardingView(onLater: {}), "onboarding")
    }

    /// One frame per step; durations go to frames.txt for ffmpeg's concat demuxer.
    func testDemoFrames() throws {
        var list = ""
        var n = 0
        func frame(_ seconds: Double) throws {
            n += 1
            let name = String(format: "frames/%03d.png", n)
            try render(panel, to: out.appendingPathComponent(name))
            list += "file '\(name)'\nduration \(seconds)\n"
        }
        try frame(1.6)                                   // panel opens
        for i in 1...3 { vm.move(1, count: vm.items.count); try frame(i == 1 ? 1.8 : 0.9) }   // ↓ through clips, image preview
        vm.move(-3, count: vm.items.count); try frame(0.8)
        for q in ["g", "gi", "git"] { vm.query = q; try frame(0.35) }                         // type to search
        try frame(1.6)
        vm.query = ""; try frame(0.8)
        vm.filter = .images; try frame(1.4)                                                    // filter chips
        vm.filter = .files; try frame(1.4)
        vm.filter = .all; try frame(0.8)
        vm.confirmingClear = true; try frame(1.6)                                              // clear all asks first
        vm.confirmingClear = false; try frame(1.2)
        list += "file '\(String(format: "frames/%03d.png", n))'\n"   // concat needs the last frame repeated
        try list.write(to: out.appendingPathComponent("frames.txt"), atomically: true, encoding: .utf8)
    }

    // MARK: - Helpers

    private var panel: some View {
        HistoryListView(vm: vm) { _ in }.frame(width: 483, height: 600)
    }

    private func shoot<V: View>(_ view: V, _ name: String, settle: TimeInterval = 1) throws {
        try render(view, to: out.appendingPathComponent("\(name).png"), settle: settle)
    }

    /// Draws the view on the design's navy backdrop in an off-screen window and saves a 2x PNG.
    private func render<V: View>(_ view: V, to url: URL, settle: TimeInterval = 0.5) throws {
        let host = NSHostingView(rootView: view.wkWindowRoot().padding(28).background(Color(hex: 0x0B1518)))
        host.frame.size = host.fittingSize
        let window = NSWindow(contentRect: host.frame, styleMask: .borderless, backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.contentView = host
        window.setFrameOrigin(NSPoint(x: -30000, y: -30000))
        window.orderFrontRegardless()
        RunLoop.main.run(until: Date().addingTimeInterval(settle))   // fonts, thumbnails, web content
        let rep = try XCTUnwrap(host.bitmapImageRepForCachingDisplay(in: host.bounds))
        host.cacheDisplay(in: host.bounds, to: rep)
        try XCTUnwrap(rep.representation(using: .png, properties: [:])).write(to: url)
        window.orderOut(nil)
    }

    private func addSampleClips(to store: HistoryStore) {
        func clip(_ kind: ClipKind, _ text: String?, app: String, png: Data? = nil, files: [URL] = []) -> CapturedClip {
            CapturedClip(kind: kind, text: text, imagePNG: png, fileURLs: files, sourceAppName: app,
                         contentHash: CapturedClip.hash(kind, png ?? Data((text ?? "").utf8)))
        }
        // Oldest first, so the newest ends up on top.
        let samples: [(CapturedClip, minutesAgo: Double, cut: Bool)] = [
            (clip(.text, "brew install --cask wiklapandu/wiklab/wiklab", app: "Terminal"), 140, false),
            (clip(.text, "Wiklab keeps everything you copy.", app: "Notes"), 62, false),
            (clip(.text, "Standup moved to Thursday, 3 PM", app: "Messages"), 31, false),
            (clip(.link, "https://developer.apple.com/documentation/appkit/nspasteboard", app: "Safari"), 14, false),
            (clip(.files, "PLAN.md\nwiklab-icon.png", app: "Finder",
                  files: [URL(fileURLWithPath: "/Users/demo/PLAN.md"), URL(fileURLWithPath: "/Users/demo/wiklab-icon.png")]), 9, true),
            (clip(.image, nil, app: "Preview", png: sampleImage()), 6, false),
            (clip(.text, "git commit -m \"Finder cut: ⌘X then ⌥⌘V\"", app: "Terminal"), 2, false),
        ]
        for (c, _, cut) in samples { store.add(c, isCut: cut) }
        for (item, s) in zip(store.items(query: ""), samples.reversed()) { item.createdAt = Date().addingTimeInterval(-s.minutesAgo * 60) }
    }

    /// A small flat illustration in the app's palette, standing in for a copied screenshot.
    private func sampleImage() -> Data {
        let size = NSSize(width: 640, height: 400)
        let image = NSImage(size: size, flipped: false) { r in
            NSColor(Color(hex: 0x36BFA9)).setFill(); r.fill()
            NSColor(Color(hex: 0xF5D76E)).setFill(); NSBezierPath(ovalIn: NSRect(x: 440, y: 230, width: 110, height: 110)).fill()
            NSColor(Color(hex: 0xF28B82)).setFill()
            let hill = NSBezierPath(); hill.move(to: .zero); hill.curve(to: NSPoint(x: 640, y: 90),
                controlPoint1: NSPoint(x: 200, y: 260), controlPoint2: NSPoint(x: 420, y: 40))
            hill.line(to: NSPoint(x: 640, y: 0)); hill.close(); hill.fill()
            NSColor(Color(hex: 0x17282D)).setFill(); NSRect(x: 0, y: 0, width: 640, height: 36).fill()
            return true
        }
        let rep = NSBitmapImageRep(data: image.tiffRepresentation!)!
        return rep.representation(using: .png, properties: [:])!
    }
}
