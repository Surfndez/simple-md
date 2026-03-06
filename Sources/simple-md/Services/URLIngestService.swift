import Foundation

enum URLIngestError: LocalizedError {
    case invalidURL
    case invalidResponse
    case unsupportedContent
    case unreadableContent

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "The value is not a valid URL."
        case .invalidResponse:
            return "The URL did not return a valid response."
        case .unsupportedContent:
            return "The URL does not look like Markdown content."
        case .unreadableContent:
            return "The URL returned data that could not be decoded as text."
        }
    }
}

struct URLIngestService {
    func parseURL(from raw: String) -> URL? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        guard let url = URL(string: trimmed), let scheme = url.scheme?.lowercased() else {
            return nil
        }
        guard scheme == "https" || scheme == "http" else {
            return nil
        }
        return url
    }

    func fetchMarkdown(from url: URL) async throws -> String {
        let request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalAndRemoteCacheData, timeoutInterval: 30)
        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw URLIngestError.invalidResponse
        }
        guard (200...299).contains(httpResponse.statusCode) else {
            throw URLIngestError.invalidResponse
        }
        guard looksLikeMarkdown(url: url, response: httpResponse, data: data) else {
            throw URLIngestError.unsupportedContent
        }

        if let utf8 = String(data: data, encoding: .utf8) {
            return utf8
        }
        if let latin = String(data: data, encoding: .isoLatin1) {
            return latin
        }
        throw URLIngestError.unreadableContent
    }

    func looksLikeMarkdown(url: URL, response: HTTPURLResponse? = nil, data: Data? = nil) -> Bool {
        if url.pathExtension.lowercased() == "md" || url.pathExtension.lowercased() == "markdown" {
            return true
        }

        let mimeType = response?.mimeType?.lowercased() ?? ""
        if mimeType.contains("markdown") || mimeType == "text/plain" {
            return true
        }

        if let data, let sample = String(data: data.prefix(4_096), encoding: .utf8)?.lowercased() {
            if sample.contains("# ") || sample.contains("```") || sample.contains("- [") || sample.contains("| ---") {
                return true
            }
        }

        return false
    }
}
