import AppKit
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        fputs("Simple MD launched.\n", stderr)
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
            NSApp.windows.first?.makeKeyAndOrderFront(nil)
        }
    }
}

@main
struct SimpleMDApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var model = AppModel()

    var body: some Scene {
        WindowGroup("Simple MD") {
            RootView(model: model)
                .preferredColorScheme(model.theme.colorScheme)
                .frame(minWidth: 980, minHeight: 620)
        }
        .windowStyle(.hiddenTitleBar)
        .commands {
            CommandGroup(replacing: .newItem) {
                Button("New Markdown File") {
                    model.createMarkdownFileFromSelection()
                }
                .keyboardShortcut("n", modifiers: .command)
                .disabled(model.selectedDirectoryForCreate == nil)

                Button("New Folder") {
                    model.createFolderFromSelection()
                }
                .keyboardShortcut("n", modifiers: [.command, .shift])
                .disabled(model.selectedDirectoryForCreate == nil)
            }

            CommandMenu("Explorer") {
                Button("Quick Open…") {
                    model.activateQuickOpen()
                }
                .keyboardShortcut("p", modifiers: .command)

                Divider()

                Button("Toggle Favorite") {
                    guard let selected = model.selectedFavoriteCandidate else { return }
                    model.toggleFavorite(for: selected)
                }
                .keyboardShortcut("f", modifiers: [.command, .option])
                .disabled(model.selectedFavoriteCandidate == nil)

                Button("Toggle File Favorite") {
                    guard let selected = model.selectedFileFavoriteCandidate else { return }
                    model.toggleFavoriteFile(for: selected)
                }
                .keyboardShortcut("f", modifiers: [.command, .option, .shift])
                .disabled(model.selectedFileFavoriteCandidate == nil)

                Button("Reveal in Finder") {
                    model.revealSelectedInFinder()
                }
                .keyboardShortcut("r", modifiers: [.command, .shift])
                .disabled(!model.selectedItemExists)

                Button("Copy Path") {
                    model.copySelectedPath()
                }
                .keyboardShortcut("c", modifiers: [.command, .shift])
                .disabled(!model.selectedItemExists)
            }

            CommandMenu("Help") {
                Button("Keyboard Shortcuts") {
                    model.showKeyboardShortcutsHelp()
                }

                Button("Markdown Quick Reference") {
                    model.showMarkdownSyntaxHelp()
                }

                Divider()

                Button("Open Project README") {
                    model.openProjectReadme()
                }

                Button("Open Markdown Guide in Browser") {
                    model.openMarkdownGuide()
                }
            }
        }

        Settings {
            SettingsView(model: model)
        }
    }
}
