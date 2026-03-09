import AppKit
import SwiftUI

struct RootView: View {
    @ObservedObject var model: AppModel
    @State private var isHelpPresented = false

    var body: some View {
        let tokens = model.themeTokens

        NavigationSplitView {
            SidebarView(model: model, tokens: tokens)
                .frame(minWidth: 260, maxWidth: 340)
        } detail: {
            WorkspaceView(model: model, tokens: tokens)
        }
        .navigationSplitViewStyle(.balanced)
        .background(WindowTitleAccessor(title: model.workspaceDisplayName))
        .background(
            LinearGradient(
                colors: [
                    tokens.windowGradientStart,
                    tokens.windowGradientEnd
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .background(
            EffectiveAppearanceObserver { darkMode in
                model.handleResolvedDarkModeChange(darkMode)
            }
        )
        .tint(tokens.accent)
        .searchable(
            text: Binding(
                get: { model.commandText },
                set: { model.updateCommandText($0) }
            ),
            isPresented: Binding(
                get: { model.isSearchPresented },
                set: { model.isSearchPresented = $0 }
            ),
            placement: .toolbar,
            prompt: "Open text/code files or paste a Markdown URL"
        )
        .searchSuggestions {
            ForEach(model.searchResults) { result in
                Button {
                    model.openQuickOpenResult(result)
                } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(result.fileName)
                        Text(result.path)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .onSubmit(of: .search) {
            model.submitCommandBar()
        }
        .toolbar {
            ToolbarItemGroup(placement: .primaryAction) {
                Button {
                    model.renameWorkspace()
                } label: {
                    Image(systemName: "briefcase")
                }
                .help("Rename workspace")

                Button {
                    model.newScratchDocument()
                } label: {
                    Image(systemName: "plus")
                }
                .help("New scratch document")

                Button {
                    showTabOverview()
                } label: {
                    Image(systemName: "square.on.square")
                }
                .help("Show all tabs")

                Menu {
                    ForEach(AppTheme.allCases) { theme in
                        Button {
                            model.setTheme(theme)
                        } label: {
                            Label(theme.title, systemImage: themeToolbarSymbol(for: theme))
                        }
                    }
                } label: {
                    Image(systemName: currentThemeToolbarSymbol)
                }
                .help("Appearance")

                Menu {
                    ForEach(AppPalette.allCases) { palette in
                        Button {
                            model.setPalette(palette)
                        } label: {
                            if model.palette == palette {
                                Label(palette.title, systemImage: "checkmark")
                            } else {
                                Text(palette.title)
                            }
                        }
                    }
                } label: {
                    Image(systemName: "paintbrush")
                }
                .help("Palette")

                Button {
                    isHelpPresented = true
                } label: {
                    Image(systemName: "questionmark.circle")
                }
                .help("Help")
            }
        }
        .sheet(isPresented: $isHelpPresented) {
            HelpSheet(model: model)
                .frame(minWidth: 620, minHeight: 560)
        }
        .overlay(alignment: .topTrailing) {
            if model.isIngestingURL {
                ProgressView("Loading URL…")
                    .padding(12)
                    .background(tokens.panelBackground, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .padding()
            }
        }
        .alert(item: $model.activeError) { error in
            Alert(
                title: Text("Something went wrong"),
                message: Text(error.message),
                dismissButton: .default(Text("OK"))
            )
        }
    }

    private var currentThemeToolbarSymbol: String {
        themeToolbarSymbol(for: model.theme)
    }

    private func themeToolbarSymbol(for theme: AppTheme) -> String {
        switch theme {
        case .light:
            return "sun.max"
        case .dark:
            return "moon"
        case .system:
            return "circle.lefthalf.filled"
        }
    }

    private func showTabOverview() {
        NSApp.sendAction(#selector(NSWindow.toggleTabOverview(_:)), to: nil, from: nil)
    }
}

private struct HelpSheet: View {
    @ObservedObject var model: AppModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Help")
                        .font(.title2.weight(.semibold))
                    Text("Shortcuts, workflow notes, and Markdown reference.")
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Button("Done") {
                    dismiss()
                }
                .keyboardShortcut(.defaultAction)
            }
            .padding(20)

            Divider()

            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    HelpSection(title: "Getting Started", lines: model.gettingStartedHelpLines)
                    HelpSection(title: "Keyboard Shortcuts", lines: model.keyboardShortcutHelpLines, monospaced: true)
                    HelpSection(title: "Markdown Quick Reference", lines: model.markdownQuickReferenceLines, monospaced: true)

                    HStack(spacing: 12) {
                        Button("Open Project README") {
                            model.openProjectReadme()
                        }

                        Button("Open Markdown Guide") {
                            model.openMarkdownGuide()
                        }
                    }
                }
                .padding(20)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }
}

private struct WindowTitleAccessor: NSViewRepresentable {
    let title: String

    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        DispatchQueue.main.async {
            view.window?.title = title
        }
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        DispatchQueue.main.async {
            nsView.window?.title = title
        }
    }
}

private struct EffectiveAppearanceObserver: NSViewRepresentable {
    let onChange: (Bool) -> Void

    func makeNSView(context: Context) -> AppearanceTrackingView {
        let view = AppearanceTrackingView()
        view.onChange = onChange
        return view
    }

    func updateNSView(_ nsView: AppearanceTrackingView, context: Context) {
        nsView.onChange = onChange
        nsView.reportAppearance()
    }
}

private final class AppearanceTrackingView: NSView {
    var onChange: (Bool) -> Void = { _ in }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        reportAppearance()
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        reportAppearance()
    }

    func reportAppearance() {
        let isDarkMode = effectiveAppearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
        DispatchQueue.main.async { [weak self] in
            self?.onChange(isDarkMode)
        }
    }
}

private struct HelpSection: View {
    let title: String
    let lines: [String]
    var monospaced: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.headline)

            ForEach(Array(lines.enumerated()), id: \.offset) { _, line in
                if line.isEmpty {
                    Spacer()
                        .frame(height: 4)
                } else {
                    Text(line)
                        .font(monospaced ? .system(.body, design: .monospaced) : .body)
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
    }
}
