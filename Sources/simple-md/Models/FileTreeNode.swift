import Foundation

@MainActor
final class FileTreeNode: ObservableObject, Identifiable {
    let id = UUID()
    let url: URL
    let isDirectory: Bool
    @Published var name: String
    @Published var children: [FileTreeNode]
    @Published var hasLoadedChildren: Bool
    @Published var isExpanded: Bool
    @Published var isLoadingChildren: Bool

    init(
        url: URL,
        isDirectory: Bool,
        name: String? = nil,
        children: [FileTreeNode] = [],
        hasLoadedChildren: Bool = false,
        isExpanded: Bool = false
    ) {
        self.url = url
        self.isDirectory = isDirectory
        self.name = name ?? FileManager.default.displayName(atPath: url.path)
        self.children = children
        self.hasLoadedChildren = hasLoadedChildren
        self.isExpanded = isExpanded
        self.isLoadingChildren = false
    }
}
