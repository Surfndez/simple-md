import SwiftUI

struct ThemeTokens {
    let windowGradientStart: Color
    let windowGradientEnd: Color
    let chromeBackground: Color
    let workspaceBackground: Color
    let panelBackground: Color
    let activeTabFill: Color
    let inactiveTabFill: Color
    let editorBackground: Color
    let editorText: Color
    let accent: Color
    let folderTint: Color

    static func make(palette: AppPalette, darkMode: Bool) -> ThemeTokens {
        switch (palette, darkMode) {
        case (.default, false):
            return makeTokens(
                start: (0.88, 0.93, 0.98, 0.75),
                end: (0.96, 0.98, 1.00, 0.55),
                chrome: (1.00, 1.00, 1.00, 0.45),
                workspace: (1.00, 1.00, 1.00, 0.52),
                panel: (1.00, 1.00, 1.00, 0.58),
                active: (0.38, 0.58, 0.98, 0.24),
                inactive: (1.00, 1.00, 1.00, 0.35),
                editor: (1.00, 1.00, 1.00, 0.72),
                text: (0.14, 0.16, 0.18),
                accent: (0.19, 0.43, 0.84),
                folder: (0.95, 0.79, 0.34)
            )
        case (.default, true):
            return makeTokens(
                start: (0.12, 0.14, 0.18, 0.90),
                end: (0.09, 0.11, 0.14, 0.86),
                chrome: (0.00, 0.00, 0.00, 0.25),
                workspace: (0.00, 0.00, 0.00, 0.24),
                panel: (1.00, 1.00, 1.00, 0.12),
                active: (0.53, 0.70, 1.00, 0.25),
                inactive: (1.00, 1.00, 1.00, 0.08),
                editor: (0.14, 0.16, 0.20, 0.95),
                text: (0.90, 0.93, 0.97),
                accent: (0.55, 0.74, 1.00),
                folder: (0.95, 0.78, 0.38)
            )
        case (.calm, false):
            return makeTokens(
                start: (0.93, 0.90, 0.85, 0.88),
                end: (0.87, 0.91, 0.93, 0.70),
                chrome: (0.94, 0.91, 0.86, 0.78),
                workspace: (0.93, 0.94, 0.90, 0.78),
                panel: (0.89, 0.86, 0.81, 0.84),
                active: (0.34, 0.46, 0.45, 0.52),
                inactive: (0.83, 0.81, 0.77, 0.76),
                editor: (0.96, 0.94, 0.90, 0.96),
                text: (0.13, 0.15, 0.16),
                accent: (0.27, 0.41, 0.40),
                folder: (0.73, 0.58, 0.34)
            )
        case (.calm, true):
            return makeTokens(
                start: (0.14, 0.16, 0.18, 0.90),
                end: (0.17, 0.19, 0.20, 0.85),
                chrome: (0.12, 0.13, 0.14, 0.62),
                workspace: (0.14, 0.15, 0.16, 0.70),
                panel: (0.22, 0.23, 0.24, 0.56),
                active: (0.53, 0.63, 0.62, 0.38),
                inactive: (1.00, 1.00, 1.00, 0.10),
                editor: (0.16, 0.18, 0.19, 0.96),
                text: (0.89, 0.90, 0.88),
                accent: (0.58, 0.71, 0.69),
                folder: (0.86, 0.74, 0.55)
            )
        case (.vscodeClassic, false):
            return makeTokens(
                start: (0.94, 0.94, 0.94, 0.90),
                end: (0.98, 0.98, 0.98, 0.65),
                chrome: (1.00, 1.00, 1.00, 0.62),
                workspace: (0.99, 0.99, 0.99, 0.68),
                panel: (1.00, 1.00, 1.00, 0.76),
                active: (0.00, 0.48, 0.75, 0.28),
                inactive: (0.92, 0.92, 0.92, 0.84),
                editor: (1.00, 1.00, 1.00, 0.95),
                text: (0.12, 0.12, 0.12),
                accent: (0.00, 0.48, 0.75),
                folder: (0.86, 0.72, 0.37)
            )
        case (.vscodeClassic, true):
            return makeTokens(
                start: (0.14, 0.14, 0.14, 0.94),
                end: (0.10, 0.10, 0.10, 0.88),
                chrome: (0.00, 0.00, 0.00, 0.30),
                workspace: (0.06, 0.06, 0.06, 0.46),
                panel: (0.18, 0.18, 0.18, 0.62),
                active: (0.00, 0.48, 0.75, 0.34),
                inactive: (1.00, 1.00, 1.00, 0.08),
                editor: (0.12, 0.12, 0.12, 0.98),
                text: (0.83, 0.83, 0.83),
                accent: (0.30, 0.76, 1.00),
                folder: (0.95, 0.80, 0.40)
            )
        case (.github, false):
            return makeTokens(
                start: (0.95, 0.97, 0.99, 0.88),
                end: (0.99, 0.99, 1.00, 0.64),
                chrome: (1.00, 1.00, 1.00, 0.60),
                workspace: (0.97, 0.98, 0.99, 0.64),
                panel: (1.00, 1.00, 1.00, 0.78),
                active: (0.04, 0.41, 0.85, 0.24),
                inactive: (0.94, 0.95, 0.97, 0.86),
                editor: (1.00, 1.00, 1.00, 0.97),
                text: (0.14, 0.16, 0.18),
                accent: (0.04, 0.41, 0.85),
                folder: (0.82, 0.68, 0.34)
            )
        case (.github, true):
            return makeTokens(
                start: (0.07, 0.09, 0.12, 0.96),
                end: (0.09, 0.13, 0.20, 0.84),
                chrome: (0.05, 0.08, 0.12, 0.58),
                workspace: (0.07, 0.11, 0.16, 0.62),
                panel: (0.09, 0.14, 0.20, 0.74),
                active: (0.35, 0.65, 1.00, 0.30),
                inactive: (1.00, 1.00, 1.00, 0.08),
                editor: (0.05, 0.07, 0.10, 0.98),
                text: (0.79, 0.82, 0.85),
                accent: (0.35, 0.65, 1.00),
                folder: (0.87, 0.73, 0.39)
            )
        case (.one, false):
            return makeTokens(
                start: (0.96, 0.97, 0.99, 0.90),
                end: (0.99, 0.99, 1.00, 0.62),
                chrome: (0.98, 0.98, 0.99, 0.64),
                workspace: (0.97, 0.98, 0.99, 0.66),
                panel: (1.00, 1.00, 1.00, 0.80),
                active: (0.25, 0.47, 0.95, 0.26),
                inactive: (0.92, 0.93, 0.95, 0.84),
                editor: (0.99, 0.99, 0.99, 0.98),
                text: (0.22, 0.23, 0.26),
                accent: (0.25, 0.47, 0.95),
                folder: (0.79, 0.65, 0.33)
            )
        case (.one, true):
            return makeTokens(
                start: (0.16, 0.18, 0.22, 0.95),
                end: (0.12, 0.14, 0.18, 0.88),
                chrome: (0.11, 0.13, 0.17, 0.60),
                workspace: (0.14, 0.16, 0.20, 0.64),
                panel: (0.17, 0.19, 0.24, 0.70),
                active: (0.38, 0.68, 0.94, 0.30),
                inactive: (1.00, 1.00, 1.00, 0.08),
                editor: (0.16, 0.18, 0.21, 0.98),
                text: (0.67, 0.70, 0.75),
                accent: (0.38, 0.68, 0.94),
                folder: (0.90, 0.76, 0.42)
            )
        case (.solarized, false):
            return makeTokens(
                start: (0.99, 0.96, 0.89, 0.92),
                end: (0.96, 0.93, 0.83, 0.70),
                chrome: (0.98, 0.95, 0.86, 0.70),
                workspace: (0.99, 0.96, 0.88, 0.72),
                panel: (0.98, 0.95, 0.86, 0.82),
                active: (0.15, 0.55, 0.82, 0.24),
                inactive: (0.94, 0.90, 0.80, 0.84),
                editor: (0.99, 0.97, 0.90, 0.98),
                text: (0.40, 0.48, 0.51),
                accent: (0.15, 0.55, 0.82),
                folder: (0.76, 0.59, 0.30)
            )
        case (.solarized, true):
            return makeTokens(
                start: (0.00, 0.17, 0.21, 0.96),
                end: (0.01, 0.22, 0.28, 0.86),
                chrome: (0.00, 0.20, 0.25, 0.56),
                workspace: (0.01, 0.22, 0.27, 0.62),
                panel: (0.03, 0.26, 0.32, 0.70),
                active: (0.16, 0.54, 0.57, 0.30),
                inactive: (1.00, 1.00, 1.00, 0.09),
                editor: (0.00, 0.17, 0.21, 0.98),
                text: (0.58, 0.63, 0.63),
                accent: (0.16, 0.54, 0.57),
                folder: (0.84, 0.72, 0.46)
            )
        case (.nord, false):
            return makeTokens(
                start: (0.92, 0.94, 0.97, 0.90),
                end: (0.88, 0.91, 0.95, 0.68),
                chrome: (0.93, 0.94, 0.97, 0.70),
                workspace: (0.92, 0.94, 0.97, 0.74),
                panel: (0.90, 0.92, 0.95, 0.84),
                active: (0.37, 0.51, 0.67, 0.32),
                inactive: (0.86, 0.89, 0.93, 0.84),
                editor: (0.93, 0.94, 0.97, 0.98),
                text: (0.18, 0.20, 0.25),
                accent: (0.37, 0.51, 0.67),
                folder: (0.76, 0.64, 0.38)
            )
        case (.nord, true):
            return makeTokens(
                start: (0.18, 0.20, 0.25, 0.96),
                end: (0.13, 0.15, 0.19, 0.88),
                chrome: (0.11, 0.13, 0.17, 0.58),
                workspace: (0.15, 0.16, 0.21, 0.64),
                panel: (0.23, 0.26, 0.32, 0.72),
                active: (0.53, 0.75, 0.82, 0.30),
                inactive: (1.00, 1.00, 1.00, 0.09),
                editor: (0.18, 0.20, 0.25, 0.98),
                text: (0.84, 0.87, 0.91),
                accent: (0.53, 0.75, 0.82),
                folder: (0.90, 0.78, 0.46)
            )
        case (.dracula, false):
            return makeTokens(
                start: (0.96, 0.95, 0.99, 0.92),
                end: (0.93, 0.92, 0.98, 0.70),
                chrome: (0.96, 0.95, 0.99, 0.74),
                workspace: (0.96, 0.95, 0.99, 0.76),
                panel: (0.95, 0.94, 0.99, 0.84),
                active: (0.39, 0.45, 0.64, 0.30),
                inactive: (0.90, 0.89, 0.95, 0.84),
                editor: (0.97, 0.97, 0.98, 0.98),
                text: (0.16, 0.17, 0.21),
                accent: (0.39, 0.45, 0.64),
                folder: (0.77, 0.63, 0.36)
            )
        case (.dracula, true):
            return makeTokens(
                start: (0.16, 0.16, 0.21, 0.96),
                end: (0.11, 0.12, 0.17, 0.90),
                chrome: (0.11, 0.10, 0.16, 0.58),
                workspace: (0.13, 0.12, 0.19, 0.64),
                panel: (0.18, 0.18, 0.25, 0.72),
                active: (0.55, 0.91, 0.98, 0.32),
                inactive: (1.00, 1.00, 1.00, 0.10),
                editor: (0.16, 0.16, 0.21, 0.98),
                text: (0.97, 0.97, 0.95),
                accent: (0.55, 0.91, 0.98),
                folder: (0.95, 0.80, 0.43)
            )
        case (.monokai, false):
            return makeTokens(
                start: (0.96, 0.96, 0.92, 0.92),
                end: (0.95, 0.94, 0.89, 0.70),
                chrome: (0.96, 0.96, 0.92, 0.72),
                workspace: (0.96, 0.95, 0.91, 0.74),
                panel: (0.96, 0.95, 0.90, 0.84),
                active: (0.06, 0.46, 0.82, 0.26),
                inactive: (0.91, 0.90, 0.84, 0.84),
                editor: (0.97, 0.97, 0.93, 0.98),
                text: (0.15, 0.15, 0.13),
                accent: (0.06, 0.46, 0.82),
                folder: (0.78, 0.64, 0.34)
            )
        case (.monokai, true):
            return makeTokens(
                start: (0.16, 0.16, 0.13, 0.96),
                end: (0.12, 0.12, 0.10, 0.88),
                chrome: (0.10, 0.10, 0.08, 0.58),
                workspace: (0.14, 0.14, 0.11, 0.64),
                panel: (0.20, 0.19, 0.16, 0.72),
                active: (0.40, 0.85, 0.94, 0.30),
                inactive: (1.00, 1.00, 1.00, 0.09),
                editor: (0.16, 0.16, 0.13, 0.98),
                text: (0.97, 0.97, 0.95),
                accent: (0.40, 0.85, 0.94),
                folder: (0.92, 0.77, 0.44)
            )
        case (.catppuccin, false):
            return makeTokens(
                start: (0.94, 0.95, 0.98, 0.92),
                end: (0.90, 0.92, 0.97, 0.70),
                chrome: (0.93, 0.94, 0.98, 0.72),
                workspace: (0.94, 0.95, 0.98, 0.74),
                panel: (0.93, 0.94, 0.98, 0.84),
                active: (0.12, 0.40, 0.96, 0.28),
                inactive: (0.88, 0.90, 0.96, 0.84),
                editor: (0.94, 0.95, 0.98, 0.98),
                text: (0.30, 0.31, 0.41),
                accent: (0.12, 0.40, 0.96),
                folder: (0.78, 0.66, 0.39)
            )
        case (.catppuccin, true):
            return makeTokens(
                start: (0.12, 0.12, 0.18, 0.96),
                end: (0.10, 0.10, 0.16, 0.90),
                chrome: (0.08, 0.08, 0.14, 0.58),
                workspace: (0.10, 0.10, 0.16, 0.64),
                panel: (0.19, 0.20, 0.29, 0.72),
                active: (0.54, 0.71, 0.98, 0.32),
                inactive: (1.00, 1.00, 1.00, 0.10),
                editor: (0.12, 0.12, 0.18, 0.98),
                text: (0.89, 0.89, 0.94),
                accent: (0.54, 0.71, 0.98),
                folder: (0.92, 0.78, 0.47)
            )
        }
    }

    private static func makeTokens(
        start: (Double, Double, Double, Double),
        end: (Double, Double, Double, Double),
        chrome: (Double, Double, Double, Double),
        workspace: (Double, Double, Double, Double),
        panel: (Double, Double, Double, Double),
        active: (Double, Double, Double, Double),
        inactive: (Double, Double, Double, Double),
        editor: (Double, Double, Double, Double),
        text: (Double, Double, Double),
        accent: (Double, Double, Double),
        folder: (Double, Double, Double)
    ) -> ThemeTokens {
        ThemeTokens(
            windowGradientStart: color(start),
            windowGradientEnd: color(end),
            chromeBackground: color(chrome),
            workspaceBackground: color(workspace),
            panelBackground: color(panel),
            activeTabFill: color(active),
            inactiveTabFill: color(inactive),
            editorBackground: color(editor),
            editorText: color(text),
            accent: color(accent),
            folderTint: color(folder)
        )
    }

    private static func color(_ rgba: (Double, Double, Double, Double)) -> Color {
        Color(red: rgba.0, green: rgba.1, blue: rgba.2, opacity: rgba.3)
    }

    private static func color(_ rgb: (Double, Double, Double)) -> Color {
        Color(red: rgb.0, green: rgb.1, blue: rgb.2)
    }
}
