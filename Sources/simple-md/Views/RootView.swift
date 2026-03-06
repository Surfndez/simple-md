import SwiftUI

struct RootView: View {
    @ObservedObject var model: AppModel

    var body: some View {
        let tokens = model.themeTokens

        NavigationSplitView {
            SidebarView(model: model, tokens: tokens)
                .frame(minWidth: 260, maxWidth: 340)
        } detail: {
            WorkspaceView(model: model, tokens: tokens)
        }
        .navigationSplitViewStyle(.balanced)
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
            prompt: "Open file path or paste Markdown URL"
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
                    model.newScratchDocument()
                } label: {
                    Label("New", systemImage: "plus")
                }

                Picker("Appearance", selection: Binding(get: { model.theme }, set: { model.setTheme($0) })) {
                    ForEach(AppTheme.allCases) { theme in
                        Text(theme.title).tag(theme)
                    }
                }
                .pickerStyle(.menu)
                .frame(width: 120)

                Picker("Palette", selection: Binding(get: { model.palette }, set: { model.setPalette($0) })) {
                    ForEach(AppPalette.allCases) { palette in
                        Text(palette.title).tag(palette)
                    }
                }
                .pickerStyle(.menu)
                .frame(width: 120)
            }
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
}
