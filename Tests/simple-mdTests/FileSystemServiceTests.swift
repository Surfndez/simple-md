import Foundation
import XCTest
@testable import simple_md

final class FileSystemServiceTests: XCTestCase {
    func testCreateRenameDeleteFile() throws {
        let service = FileSystemService()
        let tempDirectory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: tempDirectory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDirectory) }

        let created = try service.createFile(named: "draft", in: tempDirectory)
        XCTAssertTrue(FileManager.default.fileExists(atPath: created.path))
        XCTAssertEqual(created.pathExtension, "md")

        try service.writeText("# Hello", to: created)
        let readBack = try service.readText(at: created)
        XCTAssertEqual(readBack, "# Hello")

        let renamed = try service.rename(itemAt: created, to: "final.md")
        XCTAssertTrue(FileManager.default.fileExists(atPath: renamed.path))
        XCTAssertFalse(FileManager.default.fileExists(atPath: created.path))

        try service.delete(itemAt: renamed)
        XCTAssertFalse(FileManager.default.fileExists(atPath: renamed.path))
    }
}
