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
        if let utf8 = String(data: data, encoding: .utf8), isProbablyTextString(utf8) {
            return utf8
        }
        if let utf16 = String(data: data, encoding: .utf16), isProbablyTextString(utf16) {
            return utf16
        }
        if let utf16LittleEndian = String(data: data, encoding: .utf16LittleEndian),
           isProbablyTextString(utf16LittleEndian) {
            return utf16LittleEndian
        }
        if let utf16BigEndian = String(data: data, encoding: .utf16BigEndian),
           isProbablyTextString(utf16BigEndian) {
            return utf16BigEndian
        }
        if isProbablyTextData(data),
           let latin = String(data: data, encoding: .isoLatin1),
           isProbablyTextString(latin) {
            return latin
        }
        if !isProbablyTextData(data) {
            throw NSError(domain: "FileSystemService", code: 5, userInfo: [NSLocalizedDescriptionKey: "\(url.lastPathComponent) does not look like a text file."])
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
        let created = fileManager.createFile(atPath: url.path, contents: Data(), attributes: nil)
        guard created else {
            throw NSError(domain: "FileSystemService", code: 4, userInfo: [NSLocalizedDescriptionKey: "Could not create \(url.lastPathComponent)."])
        }
        return url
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

    private func isProbablyTextData(_ data: Data) -> Bool {
        guard !data.isEmpty else { return true }

        var suspiciousByteCount = 0
        let sample = data.prefix(8_192)
        for byte in sample {
            switch byte {
            case 0x09, 0x0A, 0x0D:
                continue
            case 0x20...0x7E, 0x80...0xFF:
                continue
            default:
                suspiciousByteCount += 1
            }
        }

        return Double(suspiciousByteCount) / Double(sample.count) < 0.05
    }

    private func isProbablyTextString(_ string: String) -> Bool {
        guard !string.isEmpty else { return true }

        let suspiciousScalarCount = string.unicodeScalars.reduce(into: 0) { count, scalar in
            switch scalar.value {
            case 0x09, 0x0A, 0x0D:
                break
            case 0xFFFD:
                count += 1
            default:
                if CharacterSet.controlCharacters.contains(scalar) {
                    count += 1
                }
            }
        }

        return Double(suspiciousScalarCount) / Double(string.unicodeScalars.count) < 0.05
    }
}
