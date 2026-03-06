import AppKit
import Foundation
import UniformTypeIdentifiers

struct UserFacingError: Identifiable {
    let id = UUID()
    let message: String
}

@MainActor
final class AppModel: ObservableObject {
    @Published var rootNodes: [FileTreeNode] = []
    @Published var filesRootNode: FileTreeNode?
    @Published var openDocuments: [DocumentSession] = []
    @Published var activeDocumentID: UUID?
    @Published var commandText: String = ""
    @Published var isSearchPresented: Bool = false
    @Published var searchResults: [QuickOpenResult] = []
    @Published var isIngestingURL: Bool = false
    @Published var activeError: UserFacingError?
    @Published var selectedExplorerURL: URL?
    @Published var favorites: [URL] = []
    @Published var favoriteFiles: [URL] = []
    @Published var theme: AppTheme {
        didSet {
            UserDefaults.standard.set(theme.rawValue, forKey: Self.themeDefaultsKey)
        }
    }
    @Published var palette: AppPalette {
        didSet {
            UserDefaults.standard.set(palette.rawValue, forKey: Self.paletteDefaultsKey)
        }
    }

    private let fileSystemService = FileSystemService()
    private let markdownRenderer = MarkdownRenderService()
    private let urlIngestService = URLIngestService()
    private let quickOpenService = QuickOpenService()
    private let exportService = ExportService()

    private var autosaveTasks: [UUID: Task<Void, Never>] = [:]
    private var searchTask: Task<Void, Never>?

    private static let themeDefaultsKey = "simplemd.theme"
    private static let paletteDefaultsKey = "simplemd.palette"
    private static let favoritesDefaultsKey = "simplemd.favorites"
    private static let favoriteFilesDefaultsKey = "simplemd.favoriteFiles"

    init() {
        if let rawValue = UserDefaults.standard.string(forKey: Self.themeDefaultsKey),
           let savedTheme = AppTheme(rawValue: rawValue) {
            theme = savedTheme
        } else {
            theme = .system
        }

        if let rawValue = UserDefaults.standard.string(forKey: Self.paletteDefaultsKey),
           let savedPalette = AppPalette(rawValue: rawValue) {
            palette = savedPalette
        } else {
            palette = .default
        }

        loadFavorites()
        loadRoots()
        if let firstRoot = rootNodes.first {
            setExplorerRoot(firstRoot.url)
        }
    }

    var activeDocument: DocumentSession? {
        openDocuments.first(where: { $0.id == activeDocumentID })
    }

    var effectiveDarkMode: Bool {
        switch theme {
        case .dark:
            return true
        case .light:
            return false
        case .system:
            let match = NSApp.effectiveAppearance.bestMatch(from: [.aqua, .darkAqua])
            return match == .darkAqua
        }
    }

    var themeTokens: ThemeTokens {
        ThemeTokens.make(palette: palette, darkMode: effectiveDarkMode)
    }

    var selectedDirectoryForCreate: URL? {
        guard let selectedExplorerURL else {
            return filesRootNode?.url
        }
        return directoryURL(for: selectedExplorerURL)
    }

    var selectedItemExists: Bool {
        guard let selectedExplorerURL else { return false }
        return FileManager.default.fileExists(atPath: selectedExplorerURL.path)
    }

    var selectedFavoriteCandidate: URL? {
        guard let selectedExplorerURL else { return nil }
        return directoryURL(for: selectedExplorerURL)
    }

    var selectedFileFavoriteCandidate: URL? {
        guard let selectedExplorerURL, isFile(at: selectedExplorerURL) else { return nil }
        return selectedExplorerURL
    }

    var breadcrumbItems: [ExplorerBreadcrumbItem] {
        let anchor = selectedExplorerURL ?? filesRootNode?.url
        guard let anchor else { return [] }
        return buildBreadcrumbs(for: anchor)
    }

    func loadRoots() {
        rootNodes = fileSystemService.rootLocations()
            .map { FileTreeNode(url: $0, isDirectory: true) }
    }

    func setExplorerRoot(_ url: URL) {
        let root = FileTreeNode(
            url: url,
            isDirectory: true,
            name: FileManager.default.displayName(atPath: url.path),
            hasLoadedChildren: false,
            isExpanded: true
        )
        filesRootNode = root
        selectedExplorerURL = url
        Task {
            await loadChildren(for: root)
        }
    }

    func selectLocation(_ node: FileTreeNode) {
        setExplorerRoot(node.url)
    }

    func selectFavorite(_ url: URL) {
        setExplorerRoot(url)
    }

    func selectFavoriteFile(_ url: URL) {
        openFile(at: url)
    }

    func navigateToBreadcrumb(_ item: ExplorerBreadcrumbItem) {
        if item.isDirectory {
            setExplorerRoot(item.url)
        } else {
            openFile(at: item.url)
        }
    }

    func toggleExpansion(for node: FileTreeNode) {
        guard node.isDirectory else { return }
        node.isExpanded.toggle()
        if node.isExpanded && !node.hasLoadedChildren {
            Task {
                await loadChildren(for: node)
            }
        }
    }

    func loadChildren(for node: FileTreeNode) async {
        guard node.isDirectory else { return }
        guard !node.isLoadingChildren else { return }

        node.isLoadingChildren = true
        defer { node.isLoadingChildren = false }

        do {
            let children = try fileSystemService.children(of: node.url)
            node.children = children.map { entry in
                FileTreeNode(url: entry.url, isDirectory: entry.isDirectory, name: entry.displayName)
            }
            node.hasLoadedChildren = true
        } catch {
            presentError(error)
        }
    }

    func select(node: FileTreeNode) {
        selectedExplorerURL = node.url
        if node.isDirectory {
            toggleExpansion(for: node)
            return
        }
        openFile(at: node.url)
    }

    func openFile(at url: URL) {
        selectedExplorerURL = url
        if let existing = openDocuments.first(where: { $0.fileURL?.standardizedFileURL.path == url.standardizedFileURL.path }) {
            activeDocumentID = existing.id
            return
        }

        do {
            let text = try fileSystemService.readText(at: url)
            let document = DocumentSession(
                fileURL: url,
                displayName: url.lastPathComponent,
                text: text,
                source: .local
            )
            openDocuments.append(document)
            activeDocumentID = document.id
        } catch {
            presentError(error)
        }
    }

    func newScratchDocument() {
        let number = openDocuments.filter { $0.isScratch }.count + 1
        let document = DocumentSession(
            fileURL: nil,
            displayName: "Untitled \(number)",
            text: "",
            source: .scratch
        )
        openDocuments.append(document)
        activeDocumentID = document.id
    }

    func close(document: DocumentSession) {
        autosaveTasks[document.id]?.cancel()
        autosaveTasks[document.id] = nil
        openDocuments.removeAll { $0.id == document.id }

        if activeDocumentID == document.id {
            activeDocumentID = openDocuments.last?.id
        }
    }

    func documentTextDidChange(_ document: DocumentSession) {
        document.isDirty = true
        guard case .local = document.source, let url = document.fileURL else { return }

        autosaveTasks[document.id]?.cancel()
        autosaveTasks[document.id] = Task { [weak self, weak document] in
            try? await Task.sleep(for: .milliseconds(500))
            guard let self, let document, !Task.isCancelled else { return }
            do {
                try self.fileSystemService.writeText(document.text, to: url)
                document.isDirty = false
            } catch {
                self.presentError(error)
            }
        }
    }

    func saveDocumentAs(_ document: DocumentSession) {
        let panel = NSSavePanel()
        panel.nameFieldStringValue = document.fileURL?.lastPathComponent ?? "\(document.displayName).md"
        panel.canCreateDirectories = true
        panel.allowedContentTypes = [.plainText]

        guard panel.runModal() == .OK, let url = panel.url else {
            return
        }

        do {
            try fileSystemService.writeText(document.text, to: url)
            document.fileURL = url
            document.displayName = url.lastPathComponent
            document.source = .local
            document.isDirty = false
            refreshDirectory(at: url.deletingLastPathComponent())
        } catch {
            presentError(error)
        }
    }

    func exportHTML(for document: DocumentSession) {
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "\(document.displayName.replacingOccurrences(of: ".md", with: "")).html"
        panel.canCreateDirectories = true
        panel.allowedContentTypes = [.html]
        guard panel.runModal() == .OK, let url = panel.url else {
            return
        }

        do {
            try exportService.exportHTML(
                markdown: document.text,
                darkMode: effectiveDarkMode,
                palette: palette,
                to: url
            )
        } catch {
            presentError(error)
        }
    }

    func exportPDF(for document: DocumentSession) {
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "\(document.displayName.replacingOccurrences(of: ".md", with: "")).pdf"
        panel.canCreateDirectories = true
        panel.allowedContentTypes = [.pdf]
        guard panel.runModal() == .OK, let url = panel.url else {
            return
        }

        do {
            try exportService.exportPDF(
                markdown: document.text,
                darkMode: effectiveDarkMode,
                palette: palette,
                to: url
            )
        } catch {
            presentError(error)
        }
    }

    func previewHTML(for document: DocumentSession) -> String {
        markdownRenderer.html(from: document.text, darkMode: effectiveDarkMode, palette: palette)
    }

    func updateCommandText(_ newValue: String) {
        commandText = newValue
        let trimmed = newValue.trimmingCharacters(in: .whitespacesAndNewlines)
        if urlIngestService.parseURL(from: trimmed) != nil {
            searchResults = []
            return
        }

        searchTask?.cancel()
        searchTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(180))
            guard let self, !Task.isCancelled else { return }
            let results = await self.quickOpenService.search(query: trimmed)
            guard !Task.isCancelled else { return }
            self.searchResults = results
        }
    }

    func submitCommandBar() {
        let trimmed = commandText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        if let url = urlIngestService.parseURL(from: trimmed) {
            Task {
                await ingestMarkdownURL(url)
            }
            return
        }

        let localCandidate = URL(fileURLWithPath: trimmed)
        if FileManager.default.fileExists(atPath: localCandidate.path) {
            openFile(at: localCandidate)
            commandText = ""
            searchResults = []
            isSearchPresented = false
            return
        }

        if let first = searchResults.first {
            openQuickOpenResult(first)
        }
    }

    func openQuickOpenResult(_ result: QuickOpenResult) {
        openFile(at: result.url)
        commandText = ""
        searchResults = []
        isSearchPresented = false
    }

    func activateQuickOpen() {
        isSearchPresented = true
    }

    func refreshExplorer() {
        loadRoots()
        guard filesRootNode != nil else { return }
        let refreshTarget = selectedExplorerURL.flatMap(directoryURL(for:)) ?? filesRootNode?.url
        guard let refreshTarget else { return }
        refreshDirectory(at: refreshTarget)
    }

    func createMarkdownFileFromSelection() {
        guard let directory = selectedDirectoryForCreate else { return }
        createMarkdownFile(inDirectoryURL: directory)
    }

    func createFolderFromSelection() {
        guard let directory = selectedDirectoryForCreate else { return }
        createFolder(inDirectoryURL: directory)
    }

    func revealSelectedInFinder() {
        guard let selectedExplorerURL else { return }
        revealInFinder(selectedExplorerURL)
    }

    func copySelectedPath() {
        guard let selectedExplorerURL else { return }
        copyPath(selectedExplorerURL)
    }

    func revealInFinder(_ url: URL) {
        NSWorkspace.shared.activateFileViewerSelecting([url])
    }

    func copyPath(_ url: URL) {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(url.path, forType: .string)
    }

    func isFavorite(_ url: URL) -> Bool {
        let target = url.standardizedFileURL.path
        return favorites.contains(where: { $0.standardizedFileURL.path == target })
    }

    func isFavoriteDirectory(for url: URL) -> Bool {
        guard let candidate = directoryURL(for: url) else { return false }
        return isFavorite(candidate)
    }

    func isFavoriteFile(_ url: URL) -> Bool {
        guard isFile(at: url) else { return false }
        let target = url.standardizedFileURL.path
        return favoriteFiles.contains(where: { $0.standardizedFileURL.path == target })
    }

    func toggleFavorite(for url: URL) {
        guard let candidate = directoryURL(for: url) else { return }
        let path = candidate.standardizedFileURL.path
        if let index = favorites.firstIndex(where: { $0.standardizedFileURL.path == path }) {
            favorites.remove(at: index)
        } else {
            favorites.append(candidate)
        }
        persistFavorites()
    }

    func removeFavorite(at offsets: IndexSet) {
        favorites.remove(atOffsets: offsets)
        persistFavorites()
    }

    func moveFavorite(from source: IndexSet, to destination: Int) {
        favorites.move(fromOffsets: source, toOffset: destination)
        persistFavorites()
    }

    func moveFavoriteUp(at index: Int) {
        guard index > 0, index < favorites.count else { return }
        favorites.swapAt(index, index - 1)
        persistFavorites()
    }

    func moveFavoriteDown(at index: Int) {
        guard index >= 0, index < favorites.count - 1 else { return }
        favorites.swapAt(index, index + 1)
        persistFavorites()
    }

    func clearFavorites() {
        favorites.removeAll()
        persistFavorites()
    }

    func toggleFavoriteFile(for url: URL) {
        guard isFile(at: url) else { return }
        let path = url.standardizedFileURL.path
        if let index = favoriteFiles.firstIndex(where: { $0.standardizedFileURL.path == path }) {
            favoriteFiles.remove(at: index)
        } else {
            favoriteFiles.append(url)
        }
        persistFavoriteFiles()
    }

    func removeFavoriteFile(at offsets: IndexSet) {
        favoriteFiles.remove(atOffsets: offsets)
        persistFavoriteFiles()
    }

    func moveFavoriteFileUp(at index: Int) {
        guard index > 0, index < favoriteFiles.count else { return }
        favoriteFiles.swapAt(index, index - 1)
        persistFavoriteFiles()
    }

    func moveFavoriteFileDown(at index: Int) {
        guard index >= 0, index < favoriteFiles.count - 1 else { return }
        favoriteFiles.swapAt(index, index + 1)
        persistFavoriteFiles()
    }

    func clearFavoriteFiles() {
        favoriteFiles.removeAll()
        persistFavoriteFiles()
    }

    func ingestMarkdownURL(_ url: URL) async {
        isIngestingURL = true
        defer { isIngestingURL = false }

        do {
            let markdown = try await urlIngestService.fetchMarkdown(from: url)
            let name = url.lastPathComponent.isEmpty ? (url.host ?? "Remote Document") : url.lastPathComponent
            let document = DocumentSession(
                fileURL: nil,
                displayName: name,
                text: markdown,
                source: .remote(url)
            )
            openDocuments.append(document)
            activeDocumentID = document.id
            commandText = ""
            searchResults = []
            isSearchPresented = false
        } catch {
            presentError(error)
        }
    }

    func createMarkdownFile(in node: FileTreeNode) {
        let parent = node.isDirectory ? node.url : node.url.deletingLastPathComponent()
        createMarkdownFile(inDirectoryURL: parent)
    }

    func canRenameOrDelete(_ node: FileTreeNode) -> Bool {
        if node.url.path == "/" {
            return false
        }
        if filesRootNode?.id == node.id {
            return false
        }
        return !rootNodes.contains(where: { $0.id == node.id })
    }

    func createFolder(in node: FileTreeNode) {
        let parent = node.isDirectory ? node.url : node.url.deletingLastPathComponent()
        createFolder(inDirectoryURL: parent)
    }

    func rename(node: FileTreeNode) {
        guard let newName = promptForName(
            title: "Rename",
            message: "Enter a new name:",
            defaultValue: node.url.lastPathComponent
        ) else {
            return
        }

        do {
            let oldURL = node.url
            let renamedURL = try fileSystemService.rename(itemAt: oldURL, to: newName)
            replaceFavoritesPathPrefix(from: oldURL, to: renamedURL)
            if selectedExplorerURL?.standardizedFileURL.path == oldURL.standardizedFileURL.path {
                selectedExplorerURL = renamedURL
            }
            if let openDocument = openDocuments.first(where: { $0.fileURL?.standardizedFileURL.path == oldURL.standardizedFileURL.path }) {
                openDocument.fileURL = renamedURL
                openDocument.displayName = renamedURL.lastPathComponent
                openDocument.isDirty = false
            }
            refreshDirectory(at: renamedURL.deletingLastPathComponent())
        } catch {
            presentError(error)
        }
    }

    func delete(node: FileTreeNode) {
        let alert = NSAlert()
        alert.messageText = "Delete \(node.url.lastPathComponent)?"
        alert.informativeText = "This will remove the file or folder from disk."
        alert.addButton(withTitle: "Delete")
        alert.addButton(withTitle: "Cancel")
        alert.alertStyle = .warning

        guard alert.runModal() == .alertFirstButtonReturn else {
            return
        }

        do {
            let deletedPath = node.url.standardizedFileURL.path
            try fileSystemService.delete(itemAt: node.url)
            removeFavoritesMatchingDeletedPath(deletedPath)
            if selectedExplorerURL?.standardizedFileURL.path == deletedPath {
                selectedExplorerURL = node.url.deletingLastPathComponent()
            }
            if let openIndex = openDocuments.firstIndex(where: { $0.fileURL?.standardizedFileURL.path == deletedPath }) {
                close(document: openDocuments[openIndex])
            }
            refreshDirectory(at: node.url.deletingLastPathComponent())
        } catch {
            presentError(error)
        }
    }

    func setTheme(_ selected: AppTheme) {
        theme = selected
    }

    func setPalette(_ selected: AppPalette) {
        palette = selected
    }

    private func loadFavorites() {
        let saved = UserDefaults.standard.stringArray(forKey: Self.favoritesDefaultsKey) ?? []
        favorites = saved
            .map { URL(fileURLWithPath: $0) }
            .filter { FileManager.default.fileExists(atPath: $0.path) }
        let savedFiles = UserDefaults.standard.stringArray(forKey: Self.favoriteFilesDefaultsKey) ?? []
        favoriteFiles = savedFiles
            .map { URL(fileURLWithPath: $0) }
            .filter { isFile(at: $0) }
    }

    private func persistFavorites() {
        let values = favorites.map { $0.standardizedFileURL.path }
        UserDefaults.standard.set(values, forKey: Self.favoritesDefaultsKey)
    }

    private func persistFavoriteFiles() {
        let values = favoriteFiles.map { $0.standardizedFileURL.path }
        UserDefaults.standard.set(values, forKey: Self.favoriteFilesDefaultsKey)
    }

    private func directoryURL(for url: URL) -> URL? {
        var isDirectory: ObjCBool = false
        guard FileManager.default.fileExists(atPath: url.path, isDirectory: &isDirectory) else {
            return nil
        }
        return isDirectory.boolValue ? url : url.deletingLastPathComponent()
    }

    private func isDirectory(at url: URL) -> Bool {
        var isDirectory: ObjCBool = false
        guard FileManager.default.fileExists(atPath: url.path, isDirectory: &isDirectory) else {
            return false
        }
        return isDirectory.boolValue
    }

    private func isFile(at url: URL) -> Bool {
        var isDirectory: ObjCBool = false
        guard FileManager.default.fileExists(atPath: url.path, isDirectory: &isDirectory) else {
            return false
        }
        return !isDirectory.boolValue
    }

    private func replaceFavoritesPathPrefix(from oldURL: URL, to newURL: URL) {
        let oldPath = oldURL.standardizedFileURL.path
        let newPath = newURL.standardizedFileURL.path
        let oldDirectoryPrefix = oldPath.hasSuffix("/") ? oldPath : "\(oldPath)/"

        var didUpdateFolders = false
        favorites = favorites.map { favorite in
            let path = favorite.standardizedFileURL.path
            if path == oldPath || path.hasPrefix(oldDirectoryPrefix) {
                let replaced = path.replacingOccurrences(of: oldPath, with: newPath, options: [.anchored])
                didUpdateFolders = true
                return URL(fileURLWithPath: replaced)
            }
            return favorite
        }
        if didUpdateFolders {
            persistFavorites()
        }

        var didUpdateFiles = false
        favoriteFiles = favoriteFiles.map { favorite in
            let path = favorite.standardizedFileURL.path
            if path == oldPath || path.hasPrefix(oldDirectoryPrefix) {
                let replaced = path.replacingOccurrences(of: oldPath, with: newPath, options: [.anchored])
                didUpdateFiles = true
                return URL(fileURLWithPath: replaced)
            }
            return favorite
        }
        if didUpdateFiles {
            persistFavoriteFiles()
        }
    }

    private func removeFavoritesMatchingDeletedPath(_ deletedPath: String) {
        let prefix = deletedPath.hasSuffix("/") ? deletedPath : "\(deletedPath)/"
        let folderBefore = favorites.count
        favorites.removeAll { favorite in
            let path = favorite.standardizedFileURL.path
            return path == deletedPath || path.hasPrefix(prefix)
        }
        if favorites.count != folderBefore {
            persistFavorites()
        }

        let filesBefore = favoriteFiles.count
        favoriteFiles.removeAll { favorite in
            let path = favorite.standardizedFileURL.path
            return path == deletedPath || path.hasPrefix(prefix)
        }
        if favoriteFiles.count != filesBefore {
            persistFavoriteFiles()
        }
    }

    func showKeyboardShortcutsHelp() {
        let lines = [
            "Command+P  Quick Open",
            "Command+N  New Markdown File",
            "Command+Shift+N  New Folder",
            "Command+Option+F  Toggle Folder Favorite",
            "Command+Shift+R  Reveal in Finder",
            "Command+Shift+C  Copy Path"
        ]
        presentInfoAlert(title: "Keyboard Shortcuts", message: lines.joined(separator: "\n"))
    }

    func showMarkdownSyntaxHelp() {
        let lines = [
            "# Heading 1",
            "## Heading 2",
            "",
            "- Bullet item",
            "1. Numbered item",
            "",
            "**bold**  *italic*  `code`",
            "[Link](https://example.com)",
            "![Image](https://example.com/image.png)",
            "",
            "> Blockquote",
            "```swift",
            "print(\"hello\")",
            "```"
        ]
        presentInfoAlert(title: "Markdown Quick Reference", message: lines.joined(separator: "\n"))
    }

    func openProjectReadme() {
        let cwd = URL(fileURLWithPath: FileManager.default.currentDirectoryPath, isDirectory: true)
        let candidates = [
            cwd.appendingPathComponent("README.md"),
            cwd.appendingPathComponent("readme.md")
        ]

        if let readme = candidates.first(where: { FileManager.default.fileExists(atPath: $0.path) }) {
            openFile(at: readme)
            return
        }

        presentInfoAlert(
            title: "README Not Found",
            message: "No README.md was found in the current working directory."
        )
    }

    func openMarkdownGuide() {
        guard let url = URL(string: "https://www.markdownguide.org/basic-syntax/") else { return }
        NSWorkspace.shared.open(url)
    }

    private func presentInfoAlert(title: String, message: String) {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = message
        alert.addButton(withTitle: "OK")
        alert.alertStyle = .informational
        alert.runModal()
    }

    private func buildBreadcrumbs(for url: URL) -> [ExplorerBreadcrumbItem] {
        let normalized = url.standardizedFileURL
        let components = normalized.pathComponents
        guard !components.isEmpty else { return [] }

        var path = ""
        var breadcrumbs: [ExplorerBreadcrumbItem] = []
        for (index, component) in components.enumerated() {
            if index == 0 && component == "/" {
                path = "/"
            } else if path == "/" {
                path += component
            } else {
                path += "/\(component)"
            }

            let segmentURL = URL(fileURLWithPath: path)
            let isDirectory = index < components.count - 1 || isDirectory(at: segmentURL)
            let title = displayName(for: segmentURL, fallback: component)
            breadcrumbs.append(
                ExplorerBreadcrumbItem(
                    url: segmentURL,
                    title: title,
                    isDirectory: isDirectory
                )
            )
        }
        return breadcrumbs
    }

    private func displayName(for url: URL, fallback: String) -> String {
        if url.path == "/" {
            let rootName = FileManager.default.displayName(atPath: "/")
            return rootName == "/" ? "Macintosh HD" : rootName
        }

        let display = FileManager.default.displayName(atPath: url.path)
        if display.isEmpty || display == "/" {
            return fallback
        }
        return display
    }

    private func createMarkdownFile(inDirectoryURL directory: URL) {
        guard let name = promptForName(
            title: "New Markdown File",
            message: "Enter a file name:",
            defaultValue: "notes.md"
        ) else {
            return
        }

        do {
            let createdURL = try fileSystemService.createFile(named: name, in: directory)
            refreshDirectory(at: directory)
            openFile(at: createdURL)
        } catch {
            presentError(error)
        }
    }

    private func createFolder(inDirectoryURL directory: URL) {
        guard let name = promptForName(
            title: "New Folder",
            message: "Enter a folder name:",
            defaultValue: "New Folder"
        ) else {
            return
        }

        do {
            _ = try fileSystemService.createFolder(named: name, in: directory)
            refreshDirectory(at: directory)
        } catch {
            presentError(error)
        }
    }

    private func refreshDirectory(at directoryURL: URL) {
        if let root = filesRootNode, let node = findNode(at: directoryURL, in: [root]) {
            node.hasLoadedChildren = false
            Task {
                await loadChildren(for: node)
            }
        } else {
            if let root = filesRootNode, directoryURL.standardizedFileURL.path == root.url.standardizedFileURL.path {
                root.hasLoadedChildren = false
                Task {
                    await loadChildren(for: root)
                }
            }
        }
    }

    private func findNode(at url: URL, in nodes: [FileTreeNode]) -> FileTreeNode? {
        let targetPath = url.standardizedFileURL.path
        for node in nodes {
            if node.url.standardizedFileURL.path == targetPath {
                return node
            }
            if let found = findNode(at: url, in: node.children) {
                return found
            }
        }
        return nil
    }

    private func promptForName(title: String, message: String, defaultValue: String) -> String? {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = message
        alert.alertStyle = .informational
        alert.addButton(withTitle: "OK")
        alert.addButton(withTitle: "Cancel")

        let field = NSTextField(frame: NSRect(x: 0, y: 0, width: 280, height: 24))
        field.stringValue = defaultValue
        alert.accessoryView = field

        let response = alert.runModal()
        guard response == .alertFirstButtonReturn else {
            return nil
        }

        let value = field.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        return value.isEmpty ? nil : value
    }

    private func presentError(_ error: Error) {
        activeError = UserFacingError(message: error.localizedDescription)
    }
}
