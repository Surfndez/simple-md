import XCTest
@testable import simple_md

final class MarkdownRenderServiceTests: XCTestCase {
    func testHTMLIncludesStructuredMarkdownElements() {
        let service = MarkdownRenderService()
        let html = service.html(from: "# Title\n\n**Bold** text\n\n- one\n- two", darkMode: false, palette: .default)

        XCTAssertTrue(html.contains("<h1>Title</h1>"))
        XCTAssertTrue(html.contains("<strong>Bold</strong>"))
        XCTAssertTrue(html.contains("<ul>"))
        XCTAssertTrue(html.contains("<li>one</li>"))
        XCTAssertTrue(html.contains("<style>"))
    }

    func testHTMLBlockAndLinksRender() {
        let service = MarkdownRenderService()
        let markdown = "<div align=\"center\">\n\n# Apple Flow\n\n[MIT](https://opensource.org/licenses/MIT)\n\n</div>"
        let html = service.html(from: markdown, darkMode: false, palette: .default)

        XCTAssertTrue(html.contains("<div align=\"center\">"))
        XCTAssertTrue(html.contains("<h1>Apple Flow</h1>"))
        XCTAssertTrue(html.contains("<a href=\"https://opensource.org/licenses/MIT\">MIT</a>"))
    }

    func testCalmPaletteCSSApplied() {
        let service = MarkdownRenderService()
        let html = service.html(from: "Hello", darkMode: false, palette: .calm)

        XCTAssertTrue(html.contains("#EBE4DA"))
        XCTAssertTrue(html.contains("#2E5C56"))
    }

    func testDraculaAndGitHubPaletteCSSApplied() {
        let service = MarkdownRenderService()
        let dark = service.html(from: "Hello", darkMode: true, palette: .dracula)
        let light = service.html(from: "Hello", darkMode: false, palette: .github)

        XCTAssertTrue(dark.contains("#282A36"))
        XCTAssertTrue(dark.contains("#8BE9FD"))
        XCTAssertTrue(light.contains("#F6F8FA"))
        XCTAssertTrue(light.contains("#0969DA"))
    }
}
