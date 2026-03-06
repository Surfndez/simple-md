import Foundation

struct FileSystemEntry {
    let url: URL
    let isDirectory: Bool
    let displayName: String
}

struct FileSystemService {
    private let fileManager = FileManager.default

    func rootLocations() -> [URL] {
        var urls: [URL] = []

        if let home = fileManager.homeDirectoryForCurrentUser.standardizedFileURL as URL? {
            urls.append(home)
        }
        urls.append(URL(fileURLWithPath: "/"))

        let volumeRoot = URL(fileURLWithPath: "/Volumes")
        if let volumeChildren = try? fileManager.contentsOfDirectory(
            at: volumeRoot,
            includingPropertiesForKeys: [.isDirectoryKey],
            options: [.skipsHiddenFiles]
        ) {
            urls.append(contentsOf: volumeChildren)
        }

        var seen = Set<String>()
        return urls.filter { seen.insert($0.standardizedFileURL.path).inserted }
    }

    func children(of directory: URL) throws -> [FileSystemEntry] {
        let urls = try fileManager.contentsOfDirectory(
            at: directory,
            includingPropertiesForKeys: [.isDirectoryKey, .localizedNameKey, .isHiddenKey],
            options: []
        )

        let entries = urls.compactMap { url -> FileSystemEntry? in
            guard let values = try? url.resourceValues(forKeys: [.isDirectoryKey, .localizedNameKey, .isHiddenKey]) else {
                return nil
            }
            if values.isHidden == true {
                return nil
            }
            let isDirectory = values.isDirectory ?? false
            let name = values.localizedName ?? url.lastPathComponent
            return FileSystemEntry(url: url, isDirectory: isDirectory, displayName: name)
        }

        return entries.sorted { lhs, rhs in
            if lhs.isDirectory != rhs.isDirectory {
                return lhs.isDirectory && !rhs.isDirectory
            }
            return lhs.displayName.localizedCaseInsensitiveCompare(rhs.displayName) == .orderedAscending
        }
    }

    func readText(at url: URL) throws -> String {
        let data = try Data(contentsOf: url)
        if let utf8 = String(data: data, encoding: .utf8) {
            return utf8
        }
        if let utf16 = String(data: data, encoding: .utf16) {
            return utf16
        }
        if let latin = String(data: data, encoding: .isoLatin1) {
            return latin
        }
        throw NSError(domain: "FileSystemService", code: 1, userInfo: [NSLocalizedDescriptionKey: "Unsupported text encoding for \(url.lastPathComponent)."])
    }

    func writeText(_ text: String, to url: URL) throws {
        try text.write(to: url, atomically: true, encoding: .utf8)
    }

    func createFile(named name: String, in directory: URL) throws -> URL {
        let url = directory.appendingPathComponent(name)
        guard !fileManager.fileExists(atPath: url.path) else {
            throw NSError(domain: "FileSystemService", code: 2, userInfo: [NSLocalizedDescriptionKey: "A file already exists with that name."])
        }
        let normalizedURL = url.pathExtension.isEmpty ? url.appendingPathExtension("md") : url
        let created = fileManager.createFile(atPath: normalizedURL.path, contents: Data(), attributes: nil)
        guard created else {
            throw NSError(domain: "FileSystemService", code: 4, userInfo: [NSLocalizedDescriptionKey: "Could not create \(normalizedURL.lastPathComponent)."])
        }
        return normalizedURL
    }

    func createFolder(named name: String, in directory: URL) throws -> URL {
        let url = directory.appendingPathComponent(name)
        try fileManager.createDirectory(at: url, withIntermediateDirectories: false)
        return url
    }

    func rename(itemAt url: URL, to newName: String) throws -> URL {
        let newURL = url.deletingLastPathComponent().appendingPathComponent(newName)
        guard !fileManager.fileExists(atPath: newURL.path) else {
            throw NSError(domain: "FileSystemService", code: 3, userInfo: [NSLocalizedDescriptionKey: "A file or folder already exists with that name."])
        }
        try fileManager.moveItem(at: url, to: newURL)
        return newURL
    }

    func delete(itemAt url: URL) throws {
        try fileManager.removeItem(at: url)
    }
}
