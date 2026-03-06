import Foundation

struct QuickOpenResult: Identifiable, Hashable {
    var id: String { path }
    let url: URL

    var path: String {
        url.path
    }

    var fileName: String {
        url.lastPathComponent
    }
}
