import Foundation

enum CodeLanguage: String, Equatable {
    case swift
    case cpp
    case javascript
    case typescript
    case json
    case yaml
    case html
    case css
    case shell
    case python
}

enum DocumentKind: Equatable {
    case markdown
    case code(CodeLanguage)
    case plainText

    var supportsMarkdownPreview: Bool {
        if case .markdown = self {
            return true
        }
        return false
    }
}
