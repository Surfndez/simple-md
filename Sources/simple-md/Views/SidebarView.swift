import SwiftUI

struct SidebarView: View {
    @ObservedObject var model: AppModel
    let tokens: ThemeTokens
    @State private var favoritesExpanded = true
    @State private var locationsExpanded = true
    @State private var filesExpanded = true

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 10) {
                sidebarSection(title: "Favorites", isExpanded: $favoritesExpanded, systemImage: "star.fill") {
                    if model.favorites.isEmpty {
                        Text("Pin folders from context menu")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    } else {
                        Text("Folders")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 8)
                            .padding(.top, 2)
                        ForEach(model.favorites, id: \.path) { favorite in
                            FavoriteRow(model: model, url: favorite, tokens: tokens)
                        }
                    }

                    if !model.favoriteFiles.isEmpty {
                        Text("Files")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 8)
                            .padding(.top, model.favorites.isEmpty ? 2 : 4)
                        ForEach(model.favoriteFiles, id: \.path) { favorite in
                            FavoriteFileRow(model: model, url: favorite, tokens: tokens)
                        }
                    } else if model.favorites.isEmpty {
                        Text("Pin files from context menu")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }

                sidebarSection(title: "Locations", isExpanded: $locationsExpanded, systemImage: "externaldrive") {
                    ForEach(model.rootNodes) { node in
                        LocationRow(model: model, node: node, tokens: tokens)
                    }
                }

                sidebarSection(title: "Files", isExpanded: $filesExpanded, systemImage: "folder") {
                    if let root = model.filesRootNode {
                        FileTreeRow(model: model, node: root, depth: 0, tokens: tokens)
                    } else {
                        Text("Select a location to browse")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }

                if model.filesRootNode != nil {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Path")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 8)
                        ExplorerPathBar(model: model, tokens: tokens)
                    }
                    .padding(.top, 6)
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 10)
        }
        .background(tokens.chromeBackground)
    }

    @ViewBuilder
    private func sidebarSection<Content: View>(
        title: String,
        isExpanded: Binding<Bool>,
        systemImage: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Button {
                isExpanded.wrappedValue.toggle()
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: isExpanded.wrappedValue ? "chevron.down" : "chevron.right")
                        .font(.system(size: 9, weight: .semibold))
                        .frame(width: 12, alignment: .leading)
                    Image(systemName: systemImage)
                        .font(.system(size: 11, weight: .medium))
                    Text(title)
                        .font(.system(size: 12, weight: .semibold))
                    Spacer()
                }
                .foregroundStyle(tokens.editorText.opacity(0.8))
                .padding(.vertical, 4)
            }
            .buttonStyle(.plain)

            if isExpanded.wrappedValue {
                content()
            }
        }
    }
}

private struct ExplorerPathBar: View {
    @ObservedObject var model: AppModel
    let tokens: ThemeTokens

    var body: some View {
        HStack(spacing: 8) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(Array(model.breadcrumbItems.enumerated()), id: \.element.id) { index, item in
                        if index > 0 {
                            Image(systemName: "chevron.right")
                                .font(.system(size: 9, weight: .semibold))
                                .foregroundStyle(.secondary)
                        }

                        if item.isDirectory {
                            Button {
                                model.navigateToBreadcrumb(item)
                            } label: {
                                breadcrumbLabel(item: item)
                            }
                            .buttonStyle(.plain)
                        } else {
                            breadcrumbLabel(item: item)
                                .opacity(0.9)
                        }
                    }
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 6)
            }

            Button {
                model.refreshExplorer()
            } label: {
                Image(systemName: "arrow.clockwise")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(tokens.editorText.opacity(0.85))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(tokens.panelBackground.opacity(0.72))
                    )
            }
            .buttonStyle(.plain)
            .help("Refresh file list")
        }
        .background(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(tokens.inactiveTabFill)
        )
        .padding(.horizontal, 4)
        .padding(.bottom, 4)
    }

    private func breadcrumbLabel(item: ExplorerBreadcrumbItem) -> some View {
        HStack(spacing: 5) {
            Image(systemName: item.isDirectory ? "folder.fill" : "doc.text")
                .font(.system(size: 11))
            Text(item.title)
                .font(.system(size: 12, weight: .medium))
                .lineLimit(1)
        }
        .foregroundStyle(tokens.editorText)
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(
            RoundedRectangle(cornerRadius: 7, style: .continuous)
                .fill(item.isDirectory ? tokens.panelBackground.opacity(0.7) : Color.clear)
        )
    }
}

private struct FavoriteRow: View {
    @ObservedObject var model: AppModel
    let url: URL
    let tokens: ThemeTokens

    private var isSelected: Bool {
        model.selectedExplorerURL?.standardizedFileURL.path == url.standardizedFileURL.path
    }

    var body: some View {
        Button {
            model.selectFavorite(url)
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "star.fill")
                    .foregroundStyle(tokens.folderTint)
                    .font(.system(size: 12))
                VStack(alignment: .leading, spacing: 1) {
                    Text(url.lastPathComponent.isEmpty ? url.path : url.lastPathComponent)
                        .lineLimit(1)
                        .font(.system(size: 12, weight: .medium))
                    Text(url.path)
                        .lineLimit(1)
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(isSelected ? tokens.activeTabFill : Color.clear)
            )
        }
        .buttonStyle(.plain)
        .contextMenu {
            Button("Open Folder") { model.selectFavorite(url) }
            Button("Reveal in Finder") { model.revealInFinder(url) }
            Button("Copy Path") { model.copyPath(url) }
            Divider()
            Button("Remove Favorite", role: .destructive) { model.toggleFavorite(for: url) }
        }
    }
}

private struct FavoriteFileRow: View {
    @ObservedObject var model: AppModel
    let url: URL
    let tokens: ThemeTokens

    private var isSelected: Bool {
        model.selectedExplorerURL?.standardizedFileURL.path == url.standardizedFileURL.path
    }

    var body: some View {
        Button {
            model.selectFavoriteFile(url)
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "doc.text.fill")
                    .foregroundStyle(tokens.accent)
                    .font(.system(size: 12))
                VStack(alignment: .leading, spacing: 1) {
                    Text(url.lastPathComponent)
                        .lineLimit(1)
                        .font(.system(size: 12, weight: .medium))
                    Text(url.path)
                        .lineLimit(1)
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(isSelected ? tokens.activeTabFill : Color.clear)
            )
        }
        .buttonStyle(.plain)
        .contextMenu {
            Button("Open File") { model.selectFavoriteFile(url) }
            Button("Reveal in Finder") { model.revealInFinder(url) }
            Button("Copy Path") { model.copyPath(url) }
            Divider()
            Button("Remove Favorite File", role: .destructive) { model.toggleFavoriteFile(for: url) }
        }
    }
}

private struct LocationRow: View {
    @ObservedObject var model: AppModel
    @ObservedObject var node: FileTreeNode
    let tokens: ThemeTokens

    private var isSelected: Bool {
        model.filesRootNode?.url.standardizedFileURL.path == node.url.standardizedFileURL.path
    }

    var body: some View {
        Button {
            model.selectLocation(node)
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "externaldrive")
                    .foregroundStyle(tokens.editorText.opacity(0.75))
                    .font(.system(size: 12))
                Text(node.name)
                    .lineLimit(1)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(tokens.editorText)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(isSelected ? tokens.activeTabFill : Color.clear)
            )
        }
        .buttonStyle(.plain)
        .contextMenu {
            Button("Open in Files Section") { model.selectLocation(node) }
            Button(model.isFavorite(node.url) ? "Remove Favorite" : "Add to Favorites") {
                model.toggleFavorite(for: node.url)
            }
            Divider()
            Button("Reveal in Finder") { model.revealInFinder(node.url) }
            Button("Copy Path") { model.copyPath(node.url) }
        }
    }
}

private struct FileTreeRow: View {
    @ObservedObject var model: AppModel
    @ObservedObject var node: FileTreeNode
    let depth: Int
    let tokens: ThemeTokens

    private var isSelected: Bool {
        model.selectedExplorerURL?.standardizedFileURL.path == node.url.standardizedFileURL.path
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                if node.isDirectory {
                    Button {
                        model.toggleExpansion(for: node)
                    } label: {
                        Image(systemName: node.isExpanded ? "chevron.down" : "chevron.right")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                } else {
                    Color.clear
                        .frame(width: 12, height: 12)
                }

                Image(systemName: node.isDirectory ? "folder" : "doc.text")
                    .foregroundStyle(node.isDirectory ? tokens.folderTint : tokens.editorText.opacity(0.75))
                    .font(.system(size: 13))

                Button {
                    model.select(node: node)
                } label: {
                    Text(node.name)
                        .lineLimit(1)
                        .font(.system(size: 13, weight: .medium, design: .default))
                        .foregroundStyle(tokens.editorText)
                }
                .buttonStyle(.plain)

                if node.isLoadingChildren {
                    ProgressView()
                        .controlSize(.mini)
                }

                Spacer(minLength: 0)
            }
            .padding(.leading, CGFloat(depth) * 14)
            .padding(.vertical, 4)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(isSelected ? tokens.activeTabFill : Color.clear)
            )
            .contentShape(Rectangle())
            .contextMenu {
                Button("Quick Open…") {
                    model.activateQuickOpen()
                }
                Divider()
                if !node.isDirectory {
                    Button("Open") {
                        model.select(node: node)
                    }
                }
                Button("New File") {
                    model.createFile(in: node)
                }
                Button("New Folder") {
                    model.createFolder(in: node)
                }
                Divider()
                Button(model.isFavoriteDirectory(for: node.url) ? "Remove Folder Favorite" : "Add Folder Favorite") {
                    model.toggleFavorite(for: node.url)
                }
                if !node.isDirectory {
                    Button(model.isFavoriteFile(node.url) ? "Remove File Favorite" : "Add File Favorite") {
                        model.toggleFavoriteFile(for: node.url)
                    }
                }
                Button("Reveal in Finder") {
                    model.revealInFinder(node.url)
                }
                Button("Copy Path") {
                    model.copyPath(node.url)
                }
                if model.canRenameOrDelete(node) {
                    Divider()
                    Button("Rename") {
                        model.rename(node: node)
                    }
                }
                if model.canRenameOrDelete(node) {
                    Button("Delete", role: .destructive) {
                        model.delete(node: node)
                    }
                }
            }

            if node.isDirectory && node.isExpanded {
                ForEach(node.children) { child in
                    FileTreeRow(model: model, node: child, depth: depth + 1, tokens: tokens)
                }
            }
        }
    }
}
