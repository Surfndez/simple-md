# Simple MD

Native SwiftUI macOS text/code editor with Markdown preview:

- Collapsible filesystem sidebar (create/rename/delete/new folder/new file)
- Tabbed multi-document workflow
- Plain native editing for Markdown, Swift, JavaScript/TypeScript, JSON, YAML, HTML, CSS, shell, Python, and plain text
- Per-tab Edit / Preview / Split layouts for Markdown, edit-first workflow for other text/code files
- Top search bar for quick-open and remote Markdown URL ingest
- Autosave for local files
- Markdown export to HTML and PDF
- System/Light/Dark appearance plus 10 adaptive palettes:
  `Default`, `Calm`, `VS Code Classic`, `GitHub`, `One`, `Solarized`, `Nord`,
  `Dracula`, `Monokai`, `Catppuccin`
- Sidebar sections for Favorites / Locations / Files
- Favorite folders and favorite files for quick access
- Finder-style breadcrumb path bar at the bottom of the sidebar for fast folder jumps
- Native Settings window with Explorer favorites management
- Explorer command menu shortcuts (Quick Open, Reveal in Finder, Copy Path, Favorite toggles)
- Help menu with keyboard shortcuts, markdown reference, README open, and markdown guide link
- Preview links open in the default browser

## Run

```bash
swift run
```

## Test

```bash
swift test
```

## Export .app

```bash
chmod +x scripts/export-app.sh
./scripts/export-app.sh
```

Outputs:

- `Build/SimpleMD.app`
- `Build/SimpleMD-macOS.zip`
- `Assets/AppIcon.icns` (generated from `Assets/AppIcon.svg`)

## Release Notes (v1 pre-GitHub polish)

- Repositioned the app as a lightweight native code/text editor with Markdown preview.
- Simplified the editing experience by relying on themes instead of syntax highlighting.
- Added VS Code-inspired theme pack across app chrome and markdown preview/export.
- Added favorite file workflow alongside folder favorites.
- Added Help menu utilities for discoverability.
- Refined sidebar information architecture by moving the path bar to the bottom.
