import SwiftUI

struct SettingsView: View {
    @ObservedObject var model: AppModel

    var body: some View {
        TabView {
            appearanceTab
                .tabItem {
                    Label("Appearance", systemImage: "paintpalette")
                }

            explorerTab
                .tabItem {
                    Label("Explorer", systemImage: "folder")
                }
        }
        .padding(18)
        .frame(width: 520, height: 360)
    }

    private var appearanceTab: some View {
        Form {
            Picker("Appearance", selection: Binding(get: { model.theme }, set: { model.setTheme($0) })) {
                ForEach(AppTheme.allCases) { theme in
                    Text(theme.title).tag(theme)
                }
            }

            Picker("Palette", selection: Binding(get: { model.palette }, set: { model.setPalette($0) })) {
                ForEach(AppPalette.allCases) { palette in
                    Text(palette.title).tag(palette)
                }
            }

            Text("Calm uses a softer pastel look with improved contrast for daily reading.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .formStyle(.grouped)
    }

    private var explorerTab: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                favoritesSection
                favoriteFilesSection
            }
        }
    }

    private var favoritesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Pinned Folders")
                    .font(.headline)
                Spacer()
                Button("Clear All", role: .destructive) {
                    model.clearFavorites()
                }
                .disabled(model.favorites.isEmpty)
            }

            List {
                ForEach(Array(model.favorites.enumerated()), id: \.element.path) { index, favorite in
                    HStack(spacing: 10) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(favorite.lastPathComponent.isEmpty ? favorite.path : favorite.lastPathComponent)
                            Text(favorite.path)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Button {
                            model.moveFavoriteUp(at: index)
                        } label: {
                            Image(systemName: "arrow.up")
                        }
                        .buttonStyle(.plain)
                        .disabled(index == 0)

                        Button {
                            model.moveFavoriteDown(at: index)
                        } label: {
                            Image(systemName: "arrow.down")
                        }
                        .buttonStyle(.plain)
                        .disabled(index == model.favorites.count - 1)

                        Button(role: .destructive) {
                            model.removeFavorite(at: IndexSet(integer: index))
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .frame(minHeight: 140)

            Text("Tip: right-click any folder in the sidebar and choose Add Folder Favorite.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private var favoriteFilesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Pinned Files")
                    .font(.headline)
                Spacer()
                Button("Clear All", role: .destructive) {
                    model.clearFavoriteFiles()
                }
                .disabled(model.favoriteFiles.isEmpty)
            }

            List {
                ForEach(Array(model.favoriteFiles.enumerated()), id: \.element.path) { index, favorite in
                    HStack(spacing: 10) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(favorite.lastPathComponent)
                            Text(favorite.path)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Button {
                            model.moveFavoriteFileUp(at: index)
                        } label: {
                            Image(systemName: "arrow.up")
                        }
                        .buttonStyle(.plain)
                        .disabled(index == 0)

                        Button {
                            model.moveFavoriteFileDown(at: index)
                        } label: {
                            Image(systemName: "arrow.down")
                        }
                        .buttonStyle(.plain)
                        .disabled(index == model.favoriteFiles.count - 1)

                        Button(role: .destructive) {
                            model.removeFavoriteFile(at: IndexSet(integer: index))
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .frame(minHeight: 140)

            Text("Tip: right-click any file in the sidebar and choose Add File Favorite.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}
