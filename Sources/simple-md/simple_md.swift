import AppKit
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
            NSApp.windows.first?.makeKeyAndOrderFront(nil)
        }
    }
}

private struct WorkspaceSceneView: View {
    @StateObject private var model = AppModel()

    var body: some View {
        RootView(model: model)
            .preferredColorScheme(model.theme.colorScheme)
            .frame(minWidth: 980, minHeight: 620)
            .focusedSceneObject(model)
    }
}

private struct SettingsSceneView: View {
    @StateObject private var model = AppModel()

    var body: some View {
        SettingsView(model: model)
    }
}

private struct WorkspaceCommands: Commands {
    @FocusedObject private var model: AppModel?

    var body: some Commands {
        CommandGroup(replacing: .newItem) {
            Button("New File") {
                model?.createFileFromSelection()
            }
            .keyboardShortcut("n", modifiers: .command)
            .disabled(model?.selectedDirectoryForCreate == nil)

            Button("New Folder") {
                model?.createFolderFromSelection()
            }
            .keyboardShortcut("n", modifiers: [.command, .shift])
            .disabled(model?.selectedDirectoryForCreate == nil)

            Divider()

            Button("New Scratch Document") {
                model?.newScratchDocument()
            }
            .keyboardShortcut("n", modifiers: [.command, .option])
            .disabled(model == nil)
        }

        CommandGroup(replacing: .saveItem) {
            Button("Save") {
                model?.saveActiveDocument()
            }
            .keyboardShortcut("s", modifiers: .command)
            .disabled(model?.canSaveActiveDocument != true)

            Button("Save As…") {
                model?.saveActiveDocumentAs()
            }
            .keyboardShortcut("s", modifiers: [.command, .shift])
            .disabled(model?.canSaveActiveDocument != true)
        }

        CommandMenu("Explorer") {
            Button("Quick Open…") {
                model?.activateQuickOpen()
            }
            .keyboardShortcut("p", modifiers: .command)
            .disabled(model == nil)

            Button("Refresh Explorer") {
                model?.refreshExplorer()
            }
            .keyboardShortcut("r", modifiers: .command)
            .disabled(model == nil)

            Divider()

            Button("Toggle Favorite") {
                guard let selected = model?.selectedFavoriteCandidate else { return }
                model?.toggleFavorite(for: selected)
            }
            .keyboardShortcut("f", modifiers: [.command, .option])
            .disabled(model?.selectedFavoriteCandidate == nil)

            Button("Toggle File Favorite") {
                guard let selected = model?.selectedFileFavoriteCandidate else { return }
                model?.toggleFavoriteFile(for: selected)
            }
            .keyboardShortcut("f", modifiers: [.command, .option, .shift])
            .disabled(model?.selectedFileFavoriteCandidate == nil)

            Button("Reveal in Finder") {
                model?.revealSelectedInFinder()
            }
            .keyboardShortcut("r", modifiers: [.command, .shift])
            .disabled(model?.selectedItemExists != true)

            Button("Copy Path") {
                model?.copySelectedPath()
            }
            .keyboardShortcut("c", modifiers: [.command, .shift])
            .disabled(model?.selectedItemExists != true)
        }

        CommandMenu("Document") {
            Button("Rename Workspace…") {
                model?.renameWorkspace()
            }
            .disabled(model == nil)

            Divider()

            Button("Close Current Tab") {
                model?.closeActiveDocumentOrWindow()
            }
            .keyboardShortcut("w", modifiers: .command)
            .disabled(model == nil)

            Divider()

            Button("Edit Mode") {
                model?.setActiveDocumentLayoutMode(.edit)
            }
            .keyboardShortcut("1", modifiers: .command)
            .disabled(model?.canCloseActiveDocument != true)

            Button("Preview Mode") {
                model?.setActiveDocumentLayoutMode(.preview)
            }
            .keyboardShortcut("2", modifiers: .command)
            .disabled(model?.canSetPreviewLayoutOnActiveDocument != true)

            Button("Split Mode") {
                model?.setActiveDocumentLayoutMode(.split)
            }
            .keyboardShortcut("3", modifiers: .command)
            .disabled(model?.canSetPreviewLayoutOnActiveDocument != true)

            Divider()

            Button("Export HTML…") {
                model?.exportHTMLForActiveDocument()
            }
            .disabled(model?.canExportActiveDocument != true)

            Button("Export PDF…") {
                model?.exportPDFForActiveDocument()
            }
            .disabled(model?.canExportActiveDocument != true)
        }
    }
}

@main
struct SimpleMDApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        WindowGroup("Simple MD") {
            WorkspaceSceneView()
        }
        .windowStyle(.hiddenTitleBar)
        .commands {
            WorkspaceCommands()
        }

        Settings {
            SettingsSceneView()
        }
    }
}
