import Foundation

struct DocumentKindService {
    private let extensionMap: [String: DocumentKind] = [
        "md": .markdown,
        "markdown": .markdown,
        "swift": .code(.swift),
        "c": .code(.cpp),
        "cc": .code(.cpp),
        "cp": .code(.cpp),
        "cpp": .code(.cpp),
        "cxx": .code(.cpp),
        "h": .code(.cpp),
        "hh": .code(.cpp),
        "hpp": .code(.cpp),
        "hxx": .code(.cpp),
        "ino": .code(.cpp),
        "js": .code(.javascript),
        "mjs": .code(.javascript),
        "cjs": .code(.javascript),
        "ts": .code(.typescript),
        "tsx": .code(.typescript),
        "json": .code(.json),
        "yaml": .code(.yaml),
        "yml": .code(.yaml),
        "html": .code(.html),
        "htm": .code(.html),
        "css": .code(.css),
        "scss": .code(.css),
        "sh": .code(.shell),
        "bash": .code(.shell),
        "zsh": .code(.shell),
        "py": .code(.python),
        "txt": .plainText,
        "text": .plainText,
        "log": .plainText,
        "cfg": .plainText,
        "conf": .plainText,
        "ini": .plainText
    ]

    private let exactNameMap: [String: DocumentKind] = [
        "dockerfile": .plainText,
        "makefile": .plainText,
        "gemfile": .plainText,
        "podfile": .plainText,
        "rakefile": .plainText,
        ".gitignore": .plainText,
        ".env": .plainText
    ]

    func classify(url: URL?, fallbackName: String? = nil) -> DocumentKind {
        let name = (url?.lastPathComponent ?? fallbackName ?? "").lowercased()
        if let exactMatch = exactNameMap[name] {
            return exactMatch
        }

        let ext = url?.pathExtension.lowercased() ?? URL(fileURLWithPath: name).pathExtension.lowercased()
        if let mapped = extensionMap[ext] {
            return mapped
        }

        return .plainText
    }

    func supportsQuickOpen(_ url: URL) -> Bool {
        classify(url: url) != .plainText || supportsPlainTextQuickOpen(url)
    }

    private func supportsPlainTextQuickOpen(_ url: URL) -> Bool {
        let name = url.lastPathComponent.lowercased()
        if exactNameMap[name] != nil {
            return true
        }

        let ext = url.pathExtension.lowercased()
        return extensionMap[ext] != nil
    }

    func quickOpenSpotlightFilter() -> String {
        let extensionClauses = extensionMap.keys
            .sorted()
            .map { "kMDItemFSName == \"*.\($0)\"cd" }
        let exactNameClauses = exactNameMap.keys
            .sorted()
            .map { "kMDItemFSName == \"\($0)\"cd" }
        return (extensionClauses + exactNameClauses).joined(separator: " || ")
    }
}
