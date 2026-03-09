import SwiftUI

struct WorkspaceView: View {
    @ObservedObject var model: AppModel
    let tokens: ThemeTokens

    var body: some View {
        Group {
            if model.openDocuments.isEmpty {
                ContentUnavailableView(
                    "No Document Open",
                    systemImage: "doc.text.magnifyingglass",
                    description: Text("Open a text file from the sidebar or search bar, or paste a Markdown URL.")
                )
            } else {
                VStack(spacing: 0) {
                    tabStrip
                    Divider()
                    if let active = model.activeDocument {
                        DocumentWorkspace(model: model, document: active, tokens: tokens)
                    }
                }
            }
        }
        .background(tokens.workspaceBackground)
    }

    private var tabStrip: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(model.openDocuments) { document in
                        TabStripItem(
                            document: document,
                            isActive: model.activeDocumentID == document.id,
                            tokens: tokens,
                            onSelect: {
                                model.activeDocumentID = document.id
                            },
                            onClose: {
                                model.close(document: document)
                            }
                        )
                        .id(document.id)
                    }
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
            }
            .onAppear {
                scrollToActiveTab(with: proxy, animated: false)
            }
            .onChange(of: model.activeDocumentID) { _, _ in
                scrollToActiveTab(with: proxy)
            }
            .onChange(of: model.openDocuments.map(\.id)) { _, _ in
                scrollToActiveTab(with: proxy)
            }
        }
    }

    private func scrollToActiveTab(with proxy: ScrollViewProxy, animated: Bool = true) {
        guard let activeDocumentID = model.activeDocumentID else { return }
        let action = {
            proxy.scrollTo(activeDocumentID, anchor: .center)
        }
        if animated {
            withAnimation(.easeInOut(duration: 0.18), action)
        } else {
            action()
        }
    }
}

private struct TabStripItem: View {
    @ObservedObject var document: DocumentSession
    let isActive: Bool
    let tokens: ThemeTokens
    let onSelect: () -> Void
    let onClose: () -> Void

    @State private var isHoveringTab = false
    @State private var isHoveringClose = false

    var body: some View {
        let tabShape = RoundedRectangle(cornerRadius: 12, style: .continuous)

        HStack(spacing: 6) {
            Button(action: onSelect) {
                HStack(spacing: 6) {
                    Text(document.displayName)
                        .lineLimit(1)
                        .truncationMode(.middle)
                        .font(.system(size: 12, weight: .medium))

                    if document.isDirty {
                        Circle()
                            .fill(Color.orange)
                            .frame(width: 6, height: 6)
                    }
                }
                .frame(minWidth: 88, maxWidth: 200, minHeight: 22, alignment: .leading)
                .padding(.leading, 12)
                .padding(.trailing, 8)
                .padding(.vertical, 7)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            Button(action: onClose) {
                Image(systemName: "xmark")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(closeForeground)
                    .frame(width: 24, height: 24)
                    .background(
                        Circle()
                            .fill(closeBackground)
                    )
            }
            .buttonStyle(.plain)
            .contentShape(Rectangle())
            .help("Close \(document.displayName)")
            .onHover { hovering in
                isHoveringClose = hovering
            }
        }
        .padding(.horizontal, 4)
        .padding(.vertical, 4)
        .background(
            tabShape
                .fill(tabFill)
        )
        .overlay(
            tabShape
                .strokeBorder(tabBorder, lineWidth: 1)
        )
        .contentShape(tabShape)
        .onHover { hovering in
            isHoveringTab = hovering
        }
        .animation(.easeInOut(duration: 0.12), value: isHoveringTab)
        .animation(.easeInOut(duration: 0.12), value: isHoveringClose)
        .animation(.easeInOut(duration: 0.12), value: isActive)
    }

    private var tabFill: Color {
        if isActive {
            return tokens.panelBackground
        }
        if isHoveringTab {
            return tokens.inactiveTabFill.opacity(0.92)
        }
        return tokens.inactiveTabFill
    }

    private var tabBorder: Color {
        if isActive {
            return tokens.accent.opacity(0.34)
        }
        if isHoveringTab {
            return tokens.editorText.opacity(0.12)
        }
        return Color.clear
    }

    private var closeForeground: Color {
        if isHoveringClose {
            return Color.primary
        }
        return Color.secondary
    }

    private var closeBackground: Color {
        if isHoveringClose {
            return tokens.activeTabFill.opacity(0.95)
        }
        if isActive {
            return tokens.activeTabFill.opacity(0.6)
        }
        return Color.clear
    }
}

private struct DocumentWorkspace: View {
    @ObservedObject var model: AppModel
    @ObservedObject var document: DocumentSession
    let tokens: ThemeTokens

    var body: some View {
        VStack(spacing: 0) {
            actionBar
            Divider()
            layoutContent
        }
    }

    private var actionBar: some View {
        HStack(spacing: 12) {
            if document.supportsMarkdownPreview {
                Picker("Mode", selection: $document.layoutMode) {
                    ForEach(model.availableLayoutModes(for: document)) { mode in
                        Label(mode.title, systemImage: mode.symbol).tag(mode)
                    }
                }
                .pickerStyle(.segmented)
                .frame(width: 320)
            } else {
                Label("Code Editor", systemImage: "chevron.left.forwardslash.chevron.right")
                    .font(.caption)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(tokens.inactiveTabFill, in: Capsule())
            }

            if document.isRemote {
                Label("Remote Markdown", systemImage: "icloud.and.arrow.down")
                    .font(.caption)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 5)
                    .background(tokens.inactiveTabFill, in: Capsule())
            }

            Spacer()

            if document.isRemote || document.isScratch {
                Button("Save to Mac…") {
                    model.saveDocumentAs(document)
                }
            }

            if document.supportsMarkdownPreview {
                Menu {
                    Button("Export HTML…") {
                        model.exportHTML(for: document)
                    }
                    Button("Export PDF…") {
                        model.exportPDF(for: document)
                    }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "square.and.arrow.up")
                            .font(.system(size: 12, weight: .semibold))
                        Text("Export")
                            .font(.system(size: 13, weight: .semibold))
                    }
                    .foregroundStyle(tokens.editorText)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(tokens.inactiveTabFill)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .stroke(tokens.editorText.opacity(0.18), lineWidth: 1)
                    )
                }
                .menuStyle(.borderlessButton)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(tokens.panelBackground)
    }

    @ViewBuilder
    private var layoutContent: some View {
        switch document.layoutMode {
        case .edit:
            editorPane
        case .preview:
            if document.supportsMarkdownPreview {
                previewPane
            } else {
                editorPane
            }
        case .split:
            if document.supportsMarkdownPreview {
                HSplitView {
                    editorPane
                    previewPane
                }
            } else {
                editorPane
            }
        }
    }

    private var editorPane: some View {
        CodeEditorView(
            text: Binding(
                get: { document.text },
                set: { newValue in
                    document.text = newValue
                    model.documentTextDidChange(document)
                }
            ),
            kind: document.kind,
            tokens: tokens,
            darkMode: model.effectiveDarkMode,
            palette: model.palette,
            onChange: { newValue in
                document.text = newValue
                model.documentTextDidChange(document)
            }
        )
        .background(tokens.editorBackground)
    }

    private var previewPane: some View {
        MarkdownPreviewView(html: model.previewHTML(for: document))
    }
}
