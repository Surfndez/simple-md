import Foundation

@MainActor
final class DocumentSession: ObservableObject, Identifiable {
    let id = UUID()
    @Published var fileURL: URL?
    @Published var displayName: String
    @Published var text: String
    @Published var layoutMode: DocumentLayoutMode
    @Published var isDirty: Bool
    @Published var source: DocumentSource

    init(
        fileURL: URL?,
        displayName: String,
        text: String,
        layoutMode: DocumentLayoutMode = .split,
        isDirty: Bool = false,
        source: DocumentSource
    ) {
        self.fileURL = fileURL
        self.displayName = displayName
        self.text = text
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
}
