import Foundation

enum AppPalette: String, CaseIterable, Identifiable {
    case `default`
    case calm
    case vscodeClassic
    case github
    case one
    case solarized
    case nord
    case dracula
    case monokai
    case catppuccin

    var id: String { rawValue }

    var title: String {
        switch self {
        case .default:
            return "Default"
        case .calm:
            return "Calm"
        case .vscodeClassic:
            return "VS Code Classic"
        case .github:
            return "GitHub"
        case .one:
            return "One"
        case .solarized:
            return "Solarized"
        case .nord:
            return "Nord"
        case .dracula:
            return "Dracula"
        case .monokai:
            return "Monokai"
        case .catppuccin:
            return "Catppuccin"
        }
    }
}
