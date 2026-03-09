import Foundation
import XCTest
@testable import simple_md

final class FileSystemServiceTests: XCTestCase {
    func testCreateRenameDeleteFile() throws {
        let service = FileSystemService()
        let tempDirectory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: tempDirectory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDirectory) }

        let created = try service.createFile(named: "draft.swift", in: tempDirectory)
        XCTAssertTrue(FileManager.default.fileExists(atPath: created.path))
        XCTAssertEqual(created.lastPathComponent, "draft.swift")

        try service.writeText("# Hello", to: created)
        let readBack = try service.readText(at: created)
        XCTAssertEqual(readBack, "# Hello")

        let renamed = try service.rename(itemAt: created, to: "final.md")
        XCTAssertTrue(FileManager.default.fileExists(atPath: renamed.path))
        XCTAssertFalse(FileManager.default.fileExists(atPath: created.path))

        try service.delete(itemAt: renamed)
        XCTAssertFalse(FileManager.default.fileExists(atPath: renamed.path))
    }

    func testRejectsBinaryLookingFiles() throws {
        let service = FileSystemService()
        let tempFile = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID().uuidString).bin")
        defer { try? FileManager.default.removeItem(at: tempFile) }

        try Data([0xFF, 0xD8, 0x00, 0x10]).write(to: tempFile)

        XCTAssertThrowsError(try service.readText(at: tempFile))
    }

    func testReadsUTF16TextFiles() throws {
        let service = FileSystemService()
        let tempFile = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID().uuidString).txt")
        defer { try? FileManager.default.removeItem(at: tempFile) }

        let expected = "hello utf16"
        try expected.data(using: .utf16)?.write(to: tempFile)

        let readBack = try service.readText(at: tempFile)
        XCTAssertEqual(readBack, expected)
    }
}
