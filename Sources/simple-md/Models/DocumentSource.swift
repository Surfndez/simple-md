import Foundation

enum DocumentSource: Equatable {
    case local
    case remote(URL)
    case scratch
}
