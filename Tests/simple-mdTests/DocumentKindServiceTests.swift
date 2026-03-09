import Foundation
import XCTest
@testable import simple_md

final class DocumentKindServiceTests: XCTestCase {
    private let service = DocumentKindService()

    func testClassifiesMarkdownAndCodeLanguages() {
        XCTAssertEqual(service.classify(url: URL(fileURLWithPath: "/tmp/readme.md")), .markdown)
        XCTAssertEqual(service.classify(url: URL(fileURLWithPath: "/tmp/app.swift")), .code(.swift))
        XCTAssertEqual(service.classify(url: URL(fileURLWithPath: "/tmp/BLEUARTManager.h")), .code(.cpp))
        XCTAssertEqual(service.classify(url: URL(fileURLWithPath: "/tmp/BLEUARTManager.cpp")), .code(.cpp))
        XCTAssertEqual(service.classify(url: URL(fileURLWithPath: "/tmp/sketch.ino")), .code(.cpp))
        XCTAssertEqual(service.classify(url: URL(fileURLWithPath: "/tmp/index.ts")), .code(.typescript))
        XCTAssertEqual(service.classify(url: URL(fileURLWithPath: "/tmp/config.yml")), .code(.yaml))
        XCTAssertEqual(service.classify(url: URL(fileURLWithPath: "/tmp/script.py")), .code(.python))
    }

    func testFallsBackToPlainTextForUnknownFiles() {
        XCTAssertEqual(service.classify(url: URL(fileURLWithPath: "/tmp/notes.txt")), .plainText)
        XCTAssertEqual(service.classify(url: URL(fileURLWithPath: "/tmp/Dockerfile")), .plainText)
        XCTAssertEqual(service.classify(url: nil, fallbackName: ".gitignore"), .plainText)
    }

    func testQuickOpenSupportMatchesConfiguredTypes() {
        XCTAssertTrue(service.supportsQuickOpen(URL(fileURLWithPath: "/tmp/main.swift")))
        XCTAssertTrue(service.supportsQuickOpen(URL(fileURLWithPath: "/tmp/README.md")))
        XCTAssertTrue(service.supportsQuickOpen(URL(fileURLWithPath: "/tmp/.gitignore")))
        XCTAssertFalse(service.supportsQuickOpen(URL(fileURLWithPath: "/tmp/photo.png")))
    }
}
