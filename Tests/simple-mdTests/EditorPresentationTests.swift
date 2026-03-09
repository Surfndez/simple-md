import XCTest
@testable import simple_md

final class EditorPresentationTests: XCTestCase {
    func testCodeUsesNonWrappingEditorPresentation() {
        let light = EditorPresentation.make(for: .code(.python))
        let dark = EditorPresentation.make(for: .code(.swift))

        XCTAssertEqual(light.wrapsLines, false)
        XCTAssertEqual(light.showsHorizontalScroller, true)

        XCTAssertEqual(dark.wrapsLines, false)
        XCTAssertEqual(dark.showsHorizontalScroller, true)
    }

    func testMarkdownAndPlainTextUseWrappedEditorPresentation() {
        let markdown = EditorPresentation.make(for: .markdown)
        let plainText = EditorPresentation.make(for: .plainText)

        XCTAssertEqual(markdown.wrapsLines, true)
        XCTAssertEqual(markdown.showsHorizontalScroller, false)

        XCTAssertEqual(plainText.wrapsLines, true)
        XCTAssertEqual(plainText.showsHorizontalScroller, false)
    }
}
