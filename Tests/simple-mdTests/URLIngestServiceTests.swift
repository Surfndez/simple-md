import XCTest
@testable import simple_md

final class URLIngestServiceTests: XCTestCase {
    func testParseURLAcceptsHTTPAndHTTPS() {
        let service = URLIngestService()

        XCTAssertNotNil(service.parseURL(from: "https://example.com/file.md"))
        XCTAssertNotNil(service.parseURL(from: "http://example.com/file.markdown"))
        XCTAssertNil(service.parseURL(from: "file:///tmp/test.md"))
        XCTAssertNil(service.parseURL(from: "notaurl"))
    }

    func testLooksLikeMarkdownByExtension() {
        let service = URLIngestService()
        let url = URL(string: "https://example.com/readme.md")!
        XCTAssertTrue(service.looksLikeMarkdown(url: url))
    }
}
