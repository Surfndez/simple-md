import Foundation

@MainActor
final class DocumentSession: ObservableObject, Identifiable {
    let id = UUID()
    @Published var fileURL: URL?
    @Published var displayName: String
    @Published var text: String
    @Published var previewHTML: String
    @Published var kind: DocumentKind
    @Published var layoutMode: DocumentLayoutMode
    @Published var isDirty: Bool
    @Published var source: DocumentSource

    init(
        fileURL: URL?,
        displayName: String,
        text: String,
        previewHTML: String = "",
        kind: DocumentKind,
        layoutMode: DocumentLayoutMode = .edit,
        isDirty: Bool = false,
        source: DocumentSource
    ) {
        self.fileURL = fileURL
        self.displayName = displayName
        self.text = text
        self.previewHTML = previewHTML
        self.kind = kind
        self.layoutMode = layoutMode
        self.isDirty = isDirty
        self.source = source
    }

    var isRemote: Bool {
        if case .remote = source {
            return true
        }
        return false
    }

    var isScratch: Bool {
        source == .scratch
    }

    var supportsMarkdownPreview: Bool {
        kind.supportsMarkdownPreview
    }
}
