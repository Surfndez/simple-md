import Foundation

struct ExplorerBreadcrumbItem: Identifiable, Equatable {
    var id: String { url.standardizedFileURL.path }
    let url: URL
    let title: String
    let isDirectory: Bool
}
