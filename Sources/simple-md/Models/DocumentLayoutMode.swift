import Foundation

enum DocumentLayoutMode: String, CaseIterable, Identifiable {
    case edit
    case preview
    case split

    var id: String { rawValue }

    var title: String {
        switch self {
        case .edit:
            return "Edit"
        case .preview:
            return "Preview"
        case .split:
            return "Split"
        }
    }

    var symbol: String {
        switch self {
        case .edit:
            return "pencil"
        case .preview:
            return "doc.plaintext"
        case .split:
            return "rectangle.split.2x1"
        }
    }
}
