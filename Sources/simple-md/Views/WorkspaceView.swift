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
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(model.openDocuments) { document in
                    HStack(spacing: 8) {
                        Button {
                            model.activeDocumentID = document.id
                        } label: {
                            HStack(spacing: 6) {
                                Text(document.displayName)
                                    .lineLimit(1)
                                    .font(.system(size: 12, weight: .medium))
                                if document.isDirty {
                                    Circle()
                                        .fill(Color.orange)
                                        .frame(width: 6, height: 6)
                                }
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .fill(model.activeDocumentID == document.id ? tokens.activeTabFill : Color.clear)
                            )
                        }
                        .buttonStyle(.plain)

                        Button {
                            model.close(document: document)
                        } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(.secondary)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(6)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(model.activeDocumentID == document.id ? tokens.panelBackground : tokens.inactiveTabFill)
                    )
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
        }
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
