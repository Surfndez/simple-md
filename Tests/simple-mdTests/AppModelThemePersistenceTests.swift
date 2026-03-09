import XCTest
@testable import simple_md

@MainActor
final class AppModelThemePersistenceTests: XCTestCase {
    func testLoadsSavedThemeAndPalette() {
        let defaults = UserDefaults.standard
        let themeKey = "simplemd.theme"
        let paletteKey = "simplemd.palette"
        let oldTheme = defaults.string(forKey: themeKey)
        let oldPalette = defaults.string(forKey: paletteKey)

        defer {
            if let oldTheme {
                defaults.set(oldTheme, forKey: themeKey)
            } else {
                defaults.removeObject(forKey: themeKey)
            }
            if let oldPalette {
                defaults.set(oldPalette, forKey: paletteKey)
            } else {
                defaults.removeObject(forKey: paletteKey)
            }
        }

        defaults.set(AppTheme.dark.rawValue, forKey: themeKey)
        defaults.set(AppPalette.dracula.rawValue, forKey: paletteKey)

        let model = AppModel()
        XCTAssertEqual(model.theme, .dark)
        XCTAssertEqual(model.palette, .dracula)
    }

    func testLoadsSavedFavorites() {
        let defaults = UserDefaults.standard
        let favoritesKey = "simplemd.favorites"
        let favoriteFilesKey = "simplemd.favoriteFiles"
        let oldFavorites = defaults.stringArray(forKey: favoritesKey)
        let oldFavoriteFiles = defaults.stringArray(forKey: favoriteFilesKey)
        let tempA = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        let tempB = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        let tempFile = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID().uuidString).md", isDirectory: false)
        try? FileManager.default.createDirectory(at: tempA, withIntermediateDirectories: true)
        try? FileManager.default.createDirectory(at: tempB, withIntermediateDirectories: true)
        try? "# test".data(using: .utf8)?.write(to: tempFile)

        defer {
            if let oldFavorites {
                defaults.set(oldFavorites, forKey: favoritesKey)
            } else {
                defaults.removeObject(forKey: favoritesKey)
            }
            if let oldFavoriteFiles {
                defaults.set(oldFavoriteFiles, forKey: favoriteFilesKey)
            } else {
                defaults.removeObject(forKey: favoriteFilesKey)
            }
            try? FileManager.default.removeItem(at: tempA)
            try? FileManager.default.removeItem(at: tempB)
            try? FileManager.default.removeItem(at: tempFile)
        }

        defaults.set([tempA.path, tempB.path], forKey: favoritesKey)
        defaults.set([tempFile.path], forKey: favoriteFilesKey)
        let model = AppModel()

        XCTAssertEqual(model.favorites.count, 2)
        XCTAssertEqual(model.favorites.map(\.path), [tempA.path, tempB.path])
        XCTAssertEqual(model.favoriteFiles.map(\.path), [tempFile.path])
    }

    func testBuildsBreadcrumbHierarchyForSelection() {
        let model = AppModel()
        model.selectedExplorerURL = URL(fileURLWithPath: "/Users")

        let breadcrumbs = model.breadcrumbItems
        XCTAssertGreaterThanOrEqual(breadcrumbs.count, 2)
        XCTAssertEqual(breadcrumbs.first?.url.path, "/")
        XCTAssertEqual(breadcrumbs.last?.url.path, "/Users")
        XCTAssertTrue(breadcrumbs.last?.isDirectory == true)
    }

    func testPaletteCatalogIncludesThemePack() {
        let all = Set(AppPalette.allCases.map(\.rawValue))
        let expected: Set<String> = [
            "default",
            "calm",
            "vscodeClassic",
            "github",
            "one",
            "solarized",
            "nord",
            "dracula",
            "monokai",
            "catppuccin"
        ]
        XCTAssertEqual(all, expected)
    }

    func testSystemAppearanceChangeRefreshesMarkdownPreview() async throws {
        let model = AppModel()
        let document = DocumentSession(
            fileURL: nil,
            displayName: "README.md",
            text: """
            ```swift
            print("hi")
            ```
            """,
            kind: .markdown,
            layoutMode: .split,
            source: .scratch
        )
        model.openDocuments = [document]
        model.setTheme(.system)

        try await Task.sleep(for: .milliseconds(250))
        let initialPreview = document.previewHTML

        model.handleResolvedDarkModeChange(!model.effectiveDarkMode)
        try await Task.sleep(for: .milliseconds(250))
        let refreshedPreview = document.previewHTML

        XCTAssertFalse(initialPreview.isEmpty)
        XCTAssertFalse(refreshedPreview.isEmpty)
        XCTAssertNotEqual(initialPreview, refreshedPreview)
    }

    func testNonMarkdownDocumentsOnlyExposeEditMode() {
        let model = AppModel()
        let document = DocumentSession(
            fileURL: URL(fileURLWithPath: "/tmp/main.swift"),
            displayName: "main.swift",
            text: "print(\"hi\")",
            kind: .code(.swift),
            layoutMode: .split,
            source: .local
        )

        XCTAssertEqual(model.availableLayoutModes(for: document), [.edit])

        model.normalizeLayoutMode(for: document)
        XCTAssertEqual(document.layoutMode, .edit)
    }

    func testAutosaveUsesLatestFileURLAfterPathChange() async throws {
        let model = AppModel()
        let tempDirectory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        let oldURL = tempDirectory.appendingPathComponent("draft.txt")
        let newURL = tempDirectory.appendingPathComponent("renamed.txt")
        try FileManager.default.createDirectory(at: tempDirectory, withIntermediateDirectories: true)
        try "".write(to: oldURL, atomically: true, encoding: .utf8)
        defer { try? FileManager.default.removeItem(at: tempDirectory) }

        let document = DocumentSession(
            fileURL: oldURL,
            displayName: "draft.txt",
            text: "updated text",
            kind: .plainText,
            source: .local
        )
        model.openDocuments = [document]

        model.documentTextDidChange(document)
        document.fileURL = newURL

        try await Task.sleep(for: .milliseconds(700))

        XCTAssertFalse(FileManager.default.fileExists(atPath: oldURL.path) && (try? String(contentsOf: oldURL)) == "updated text")
        XCTAssertEqual(try String(contentsOf: newURL), "updated text")
    }

    func testRetargetOpenDocumentsUpdatesDescendantsAndKind() {
        let model = AppModel()
        let oldRoot = URL(fileURLWithPath: "/tmp/project/docs", isDirectory: true)
        let newRoot = URL(fileURLWithPath: "/tmp/project/archive", isDirectory: true)
        let child = DocumentSession(
            fileURL: oldRoot.appendingPathComponent("notes.md"),
            displayName: "notes.md",
            text: "# hello",
            previewHTML: "<p>cached</p>",
            kind: .markdown,
            layoutMode: .split,
            source: .local
        )
        let sibling = DocumentSession(
            fileURL: URL(fileURLWithPath: "/tmp/project/other/main.swift"),
            displayName: "main.swift",
            text: "print(\"hi\")",
            kind: .code(.swift),
            source: .local
        )
        model.openDocuments = [child, sibling]

        model.retargetOpenDocuments(from: oldRoot, to: newRoot)

        XCTAssertEqual(child.fileURL?.path, "/tmp/project/archive/notes.md")
        XCTAssertEqual(child.displayName, "notes.md")
        XCTAssertEqual(child.kind, .markdown)
        XCTAssertEqual(sibling.fileURL?.path, "/tmp/project/other/main.swift")
    }

    func testRetargetOpenDocumentsNormalizesKindAcrossExtensionChange() {
        let model = AppModel()
        let oldURL = URL(fileURLWithPath: "/tmp/notes.md")
        let newURL = URL(fileURLWithPath: "/tmp/notes.py")
        let document = DocumentSession(
            fileURL: oldURL,
            displayName: "notes.md",
            text: "# hello",
            previewHTML: "<p>cached</p>",
            kind: .markdown,
            layoutMode: .split,
            source: .local
        )
        model.openDocuments = [document]

        model.retargetOpenDocuments(from: oldURL, to: newURL)

        XCTAssertEqual(document.kind, .code(.python))
        XCTAssertEqual(document.layoutMode, .edit)
        XCTAssertEqual(document.previewHTML, "")
    }

    func testCloseOpenDocumentsInDeletedSubtreeClosesDescendants() {
        let model = AppModel()
        let inside = DocumentSession(
            fileURL: URL(fileURLWithPath: "/tmp/project/docs/readme.md"),
            displayName: "readme.md",
            text: "# hi",
            kind: .markdown,
            source: .local
        )
        let outside = DocumentSession(
            fileURL: URL(fileURLWithPath: "/tmp/project/src/main.swift"),
            displayName: "main.swift",
            text: "print(\"hi\")",
            kind: .code(.swift),
            source: .local
        )
        model.openDocuments = [inside, outside]
        model.activeDocumentID = inside.id

        model.closeOpenDocuments(inDeletedSubtreePath: "/tmp/project/docs")

        XCTAssertEqual(model.openDocuments.map(\.displayName), ["main.swift"])
        XCTAssertEqual(model.activeDocumentID, outside.id)
    }

    func testSaveActiveDocumentWritesLocalDocumentImmediately() throws {
        let model = AppModel()
        let tempDirectory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        let fileURL = tempDirectory.appendingPathComponent("draft.py")
        try FileManager.default.createDirectory(at: tempDirectory, withIntermediateDirectories: true)
        try "print('old')".write(to: fileURL, atomically: true, encoding: .utf8)
        defer { try? FileManager.default.removeItem(at: tempDirectory) }

        let document = DocumentSession(
            fileURL: fileURL,
            displayName: "draft.py",
            text: "print('new')",
            kind: .code(.python),
            source: .local
        )
        document.isDirty = true
        model.openDocuments = [document]
        model.activeDocumentID = document.id

        model.saveActiveDocument()

        XCTAssertEqual(try String(contentsOf: fileURL), "print('new')")
        XCTAssertFalse(document.isDirty)
    }

    func testSetActiveDocumentLayoutModeIgnoresUnsupportedPreviewModes() {
        let model = AppModel()
        let document = DocumentSession(
            fileURL: URL(fileURLWithPath: "/tmp/main.swift"),
            displayName: "main.swift",
            text: "print(\"hi\")",
            kind: .code(.swift),
            layoutMode: .edit,
            source: .local
        )
        model.openDocuments = [document]
        model.activeDocumentID = document.id

        model.setActiveDocumentLayoutMode(.preview)

        XCTAssertEqual(document.layoutMode, .edit)
    }

    func testWorkspaceDisplayNameCanBeCustomized() {
        let model = AppModel()

        XCTAssertTrue(model.workspaceDisplayName.hasPrefix("Workspace "))

        model.setWorkspaceName("Client Notes")
        XCTAssertEqual(model.workspaceDisplayName, "Client Notes")

        model.setWorkspaceName("   ")
        XCTAssertTrue(model.workspaceDisplayName.hasPrefix("Workspace "))
    }
}
