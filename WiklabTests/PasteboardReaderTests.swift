import AppKit
import XCTest
@testable import Wiklab

final class PasteboardReaderTests: XCTestCase {
    var pb: NSPasteboard!

    override func setUp() {
        pb = NSPasteboard(name: .init("wiklab-test-\(UUID())"))
        pb.clearContents()
    }
    override func tearDown() { pb.releaseGlobally() }

    private func read() -> CapturedClip? { PasteboardReader.read(pb, source: nil) }

    func testPlainText() {
        pb.setString("hello world", forType: .string)
        let c = read()
        XCTAssertEqual(c?.kind, .text)
        XCTAssertEqual(c?.text, "hello world")
    }

    func testWhitespaceOnlyIsNil() {
        pb.setString("  \n\t ", forType: .string)
        XCTAssertNil(read())
    }

    func testLink() {
        pb.setString(" https://example.com/a?b=1 ", forType: .string)
        XCTAssertEqual(read()?.kind, .link)
        XCTAssertEqual(read()?.text, "https://example.com/a?b=1")
    }

    func testTextWithSpacesIsNotLink() {
        pb.setString("https://example.com is nice", forType: .string)
        XCTAssertEqual(read()?.kind, .text)
    }

    func testNonHttpSchemeIsText() {
        pb.setString("ftp://example.com", forType: .string)
        XCTAssertEqual(read()?.kind, .text)
    }

    func testRichText() {
        let attr = NSAttributedString(string: "bold", attributes: [.font: NSFont.boldSystemFont(ofSize: 12)])
        let rtf = try! attr.data(from: NSRange(location: 0, length: 4), documentAttributes: [.documentType: NSAttributedString.DocumentType.rtf])
        pb.setData(rtf, forType: .rtf)
        pb.setString("bold", forType: .string)
        let c = read()
        XCTAssertEqual(c?.kind, .richText)
        XCTAssertEqual(c?.text, "bold")
        XCTAssertEqual(c?.rtf, rtf)
    }

    func testImageFromTIFFBecomesPNG() {
        let img = NSImage(size: NSSize(width: 4, height: 4), flipped: false) { r in NSColor.red.setFill(); r.fill(); return true }
        pb.setData(img.tiffRepresentation!, forType: .tiff)
        let c = read()
        XCTAssertEqual(c?.kind, .image)
        XCTAssertEqual(c?.imagePNG?.prefix(4), Data([0x89, 0x50, 0x4E, 0x47]))
    }

    func testFilesWinOverTextAndImage() {
        let url = URL(fileURLWithPath: "/tmp/wiklab-a.txt")
        pb.writeObjects([url as NSURL])
        pb.setString("wiklab-a.txt", forType: .string)
        let c = read()
        XCTAssertEqual(c?.kind, .files)
        XCTAssertEqual(c?.fileURLs, [url])
        XCTAssertEqual(c?.text, "wiklab-a.txt")
    }

    func testLongTextIsCapped() {
        pb.setString(String(repeating: "a", count: 1_500_000), forType: .string)
        XCTAssertEqual(read()?.text?.utf8.count, 1_000_000)
    }

    func testSameContentSameHash() {
        pb.setString("same", forType: .string)
        let a = read()?.contentHash
        pb.clearContents(); pb.setString("same", forType: .string)
        XCTAssertEqual(a, read()?.contentHash)
        XCTAssertEqual(a?.count, 64)
    }

    func testEmptyPasteboardIsNil() { XCTAssertNil(read()) }

    func testCapKeepsWholeCharacters() {
        let s = String(repeating: "a", count: 999_999) + "é" + "tail"   // "é" straddles the 1 MB boundary
        let capped = PasteboardReader.cap(s)
        XCTAssertEqual(capped, String(repeating: "a", count: 999_999))
        XCTAssertFalse(capped.contains("\u{FFFD}"))
    }

    func testHugeRTFFallsBackToText() {
        pb.setData(Data(count: PasteboardReader.maxRTFBytes + 1), forType: .rtf)
        pb.setString("plain", forType: .string)
        XCTAssertEqual(read()?.kind, .text)
    }

    func testOversizedPNGIsSkipped() {
        pb.setData(Data(count: PasteboardReader.maxImageBytes + 1), forType: .png)
        XCTAssertNil(read())
    }

    func testImageWorkIsDeferred() {
        pb.setData(Data([0x89, 0x50, 0x4E, 0x47]), forType: .png)
        guard case .pending = PasteboardReader.capture(pb, source: nil) else { return XCTFail("image should be deferred") }
    }
}
