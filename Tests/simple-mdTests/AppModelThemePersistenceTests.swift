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
}
