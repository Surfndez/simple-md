import Foundation

struct QuickOpenService {
    private let kindService = DocumentKindService()

    func search(query: String, limit: Int = 30) async -> [QuickOpenResult] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count >= 2 else { return [] }
        return await Task.detached(priority: .userInitiated) {
            let service = QuickOpenService()
            return service.performSearch(query: trimmed, limit: limit)
        }.value
    }

    private func performSearch(query: String, limit: Int) -> [QuickOpenResult] {
        if let spotlightResults = runSpotlightSearch(query: query, limit: limit), !spotlightResults.isEmpty {
            return spotlightResults
        }
        return runFallbackSearch(query: query, limit: limit)
    }

    private func runSpotlightSearch(query: String, limit: Int) -> [QuickOpenResult]? {
        let predicate = spotlightPredicate(for: query)
        let process = Process()
        let outputPipe = Pipe()

        process.executableURL = URL(fileURLWithPath: "/usr/bin/mdfind")
        process.arguments = [predicate]
        process.standardOutput = outputPipe
        process.standardError = Pipe()

        do {
            try process.run()
            process.waitUntilExit()
            guard process.terminationStatus == 0 else {
                return nil
            }
            let outputData = outputPipe.fileHandleForReading.readDataToEndOfFile()
            guard let output = String(data: outputData, encoding: .utf8) else {
                return nil
            }
            let urls = output
                .split(separator: "\n")
                .prefix(limit)
                .map { URL(fileURLWithPath: String($0)) }
            return urls.map { QuickOpenResult(url: $0) }
        } catch {
            return nil
        }
    }

    private func spotlightPredicate(for query: String) -> String {
        let escaped = query.replacingOccurrences(of: "\"", with: "\\\"")
        return """
        (kMDItemFSName == "*\(escaped)*"cd || kMDItemPath == "*\(escaped)*"cd) && (\(kindService.quickOpenSpotlightFilter()))
        """
    }

    private func runFallbackSearch(query: String, limit: Int) -> [QuickOpenResult] {
        let home = URL(fileURLWithPath: NSHomeDirectory())
        guard let enumerator = FileManager.default.enumerator(
            at: home,
            includingPropertiesForKeys: [.isRegularFileKey],
            options: [.skipsHiddenFiles, .skipsPackageDescendants]
        ) else {
            return []
        }

        var results: [QuickOpenResult] = []
        let lowerQuery = query.lowercased()
        while let element = enumerator.nextObject() as? URL {
            if results.count >= limit {
                break
            }
            guard kindService.supportsQuickOpen(element) else {
                continue
            }
            let path = element.path.lowercased()
            if path.contains(lowerQuery) {
                results.append(QuickOpenResult(url: element))
            }
        }

        return results
    }
}
