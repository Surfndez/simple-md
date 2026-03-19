# Simple MD

Native macOS editor for Markdown, notes, and lightweight code editing with a fast built-in preview.

Simple MD keeps the workflow straightforward: open a folder, edit text, preview Markdown, and export when you need to share.

## Gallery

<p align="center">
  <img src="media/screen1.png" alt="Simple MD main editor view" width="48%" />
  <img src="media/screen2.png" alt="Simple MD markdown preview and editor layout" width="48%" />
</p>
<p align="center">
  <img src="media/screen3.png" alt="Simple MD sidebar and multi-document workflow" width="48%" />
  <img src="media/screen4.png" alt="Simple MD settings and theme options" width="48%" />
</p>

## Download And Run

1. Download `Build/SimpleMD-macOS.zip`.
2. Unzip it.
3. Open `SimpleMD.app`.

No setup, package manager, or terminal steps are required for normal use.

## Why Simple MD

- Native SwiftUI macOS app with a clean, lightweight feel
- Markdown edit, preview, and split view modes
- Multi-document tabs for working across notes and files
- Built-in file explorer with create, rename, delete, and folder actions
- Quick Open for fast file switching
- Remote Markdown URL ingest from the top search bar
- Autosave for local files
- HTML and PDF export for Markdown documents
- Light, dark, system, and multiple built-in visual themes

## Good Fit For

- Writing Markdown docs and notes
- Reviewing README files and documentation locally
- Editing plain text and lightweight code files without a heavy IDE
- Working inside project folders with quick navigation and preview

## Supported Files

Simple MD is designed first for Markdown, and also handles common text and code files including:

- Markdown
- Swift
- JavaScript / TypeScript
- JSON
- YAML
- HTML
- CSS
- Shell scripts
- Python
- Plain text

## Core Workflow

- Open a folder and browse files from the sidebar
- Favorite folders and files you return to often
- Switch between open documents with tabs
- Use Edit, Preview, or Split layout for Markdown
- Export Markdown to HTML or PDF when needed

## Themes And Appearance

Simple MD supports system, light, and dark appearance modes plus built-in palettes:

`Default`, `Calm`, `VS Code Classic`, `GitHub`, `One`, `Solarized`, `Nord`, `Dracula`, `Monokai`, `Catppuccin`

## For Developers

Run locally:

```bash
swift run
```

Run tests:

```bash
swift test
```

Export the app bundle:

```bash
chmod +x scripts/export-app.sh
./scripts/export-app.sh
```

Build artifacts:

- `Build/SimpleMD.app`
- `Build/SimpleMD-macOS.zip`
- `Assets/AppIcon.icns` generated from `Assets/AppIcon.svg`
