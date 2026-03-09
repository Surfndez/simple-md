import Foundation

struct EditorPresentation: Equatable {
    let wrapsLines: Bool
    let showsHorizontalScroller: Bool

    static func make(for kind: DocumentKind) -> EditorPresentation {
        switch kind {
        case .markdown:
            return EditorPresentation(
                wrapsLines: true,
                showsHorizontalScroller: false
            )
        case .code:
            return EditorPresentation(
                wrapsLines: false,
                showsHorizontalScroller: true
            )
        case .plainText:
            return EditorPresentation(
                wrapsLines: true,
                showsHorizontalScroller: false
            )
        }
    }
}
