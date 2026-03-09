import AppKit
import SwiftUI
import XCTest
@testable import simple_md

@MainActor
final class CodeEditorViewTests: XCTestCase {
    func testCodeDocumentsKeepPlainStylingAfterExternalSync() async {
        let harness = makeHarness()
        let initial = """
        let value = "hello"
        print(value)
        """
        let updated = """
        let total = 42
        print(total)
        """

        apply(
            initial,
            kind: .code(.swift),
            palette: .default,
            darkMode: false,
            harness: harness
        )
        XCTAssertEqual(harness.textView.string, initial)
        assertPlainStyles(in: harness.textView)

        apply(
            updated,
            kind: .code(.swift),
            palette: .default,
            darkMode: false,
            harness: harness
        )
        XCTAssertEqual(harness.textView.string, updated)
        assertPlainStyles(in: harness.textView)

        try? await Task.sleep(for: .milliseconds(1200))

        XCTAssertEqual(harness.textView.string, updated)
        assertPlainStyles(in: harness.textView)
    }

    func testMarkdownDocumentsUsePlainEditorStyling() {
        let harness = makeHarness()
        let markdown = """
        # Title

        Use `inline` and **bold** text.

        - item
        """

        apply(
            markdown,
            kind: .markdown,
            palette: .github,
            darkMode: false,
            harness: harness
        )

        XCTAssertEqual(harness.textView.string, markdown)
        assertPlainStyles(in: harness.textView)
    }

    func testPlainTextDocumentsUseSinglePlainStyle() {
        let harness = makeHarness()
        let text = """
        plain line one
        plain line two
        """
        let tokens = ThemeTokens.make(palette: .calm, darkMode: true)

        harness.coordinator.updateEditor(
            to: harness.textView,
            storage: harness.storage,
            text: text,
            kind: .plainText,
            tokens: tokens,
            darkMode: true,
            palette: .calm
        )

        XCTAssertEqual(harness.textView.string, text)
        XCTAssertEqual(styleSignatures(in: harness.textView).count, 1)
        assertAllForegroundColors(in: harness.textView, match: NSColor(tokens.editorText))
    }

    func testThemeChangeRestylesPlainContentWithoutAddingSyntaxStyles() {
        let harness = makeHarness()
        let text = """
        let value = "hello"
        print(value)
        """

        apply(
            text,
            kind: .code(.swift),
            palette: .default,
            darkMode: false,
            harness: harness
        )
        let originalBackground = harness.textView.backgroundColor

        apply(
            text,
            kind: .code(.swift),
            palette: .dracula,
            darkMode: true,
            harness: harness
        )

        XCTAssertEqual(harness.textView.string, text)
        XCTAssertFalse(colorsEqual(harness.textView.backgroundColor, originalBackground))
        assertPlainStyles(in: harness.textView)
        let expectedTextColor = NSColor(ThemeTokens.make(palette: .dracula, darkMode: true).editorText)
        assertAllForegroundColors(in: harness.textView, match: expectedTextColor)
    }

    func testLanguageChangeKeepsExistingContentPlain() {
        let harness = makeHarness()
        let text = """
        const value = 1
        console.log(value)
        """

        apply(
            text,
            kind: .code(.javascript),
            palette: .default,
            darkMode: false,
            harness: harness
        )

        apply(
            text,
            kind: .code(.typescript),
            palette: .default,
            darkMode: false,
            harness: harness
        )

        XCTAssertEqual(harness.textView.string, text)
        assertPlainStyles(in: harness.textView)
    }

    private func apply(
        _ text: String,
        kind: DocumentKind,
        palette: AppPalette,
        darkMode: Bool,
        harness: EditorHarness
    ) {
        let tokens = ThemeTokens.make(palette: palette, darkMode: darkMode)
        harness.coordinator.updateEditor(
            to: harness.textView,
            storage: harness.storage,
            text: text,
            kind: kind,
            tokens: tokens,
            darkMode: darkMode,
            palette: palette
        )
    }

    private func makeHarness() -> EditorHarness {
        let storage = NSTextStorage()
        let layoutManager = NSLayoutManager()
        let container = NSTextContainer(
            containerSize: NSSize(
                width: CGFloat.greatestFiniteMagnitude,
                height: CGFloat.greatestFiniteMagnitude
            )
        )
        container.widthTracksTextView = false
        storage.addLayoutManager(layoutManager)
        layoutManager.addTextContainer(container)

        let textView = NSTextView(frame: .zero, textContainer: container)
        let scrollView = NSScrollView()
        scrollView.documentView = textView

        let view = CodeEditorView(
            text: .constant(""),
            kind: .plainText,
            tokens: ThemeTokens.make(palette: .default, darkMode: false),
            darkMode: false,
            palette: .default,
            onChange: { _ in }
        )

        return EditorHarness(
            coordinator: CodeEditorView.Coordinator(view),
            storage: storage,
            textView: textView
        )
    }

    private func assertPlainStyles(
        in textView: NSTextView,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        let signatures = styleSignatures(in: textView)
        XCTAssertEqual(signatures.count, 1, file: file, line: line)
    }

    private func assertAllForegroundColors(
        in textView: NSTextView,
        match expected: NSColor,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        guard let storage = textView.textStorage, storage.length > 0 else {
            XCTFail("Expected attributed content", file: file, line: line)
            return
        }

        storage.enumerateAttribute(
            .foregroundColor,
            in: NSRange(location: 0, length: storage.length),
            options: []
        ) { value, _, stop in
            guard let color = value as? NSColor else {
                XCTFail("Expected a foreground color on each range", file: file, line: line)
                stop.pointee = true
                return
            }

            if !colorsEqual(color, expected) {
                XCTFail("Expected a single plain-text foreground color", file: file, line: line)
                stop.pointee = true
            }
        }
    }

    private func styleSignatures(in textView: NSTextView) -> Set<String> {
        guard let storage = textView.textStorage, storage.length > 0 else {
            return []
        }

        var signatures: Set<String> = []
        storage.enumerateAttributes(
            in: NSRange(location: 0, length: storage.length),
            options: []
        ) { attributes, _, _ in
            let foreground = colorSignature(attributes[.foregroundColor] as? NSColor)
            let background = colorSignature(attributes[.backgroundColor] as? NSColor)
            let font = attributes[.font] as? NSFont
            let fontName = font?.fontName ?? "nil"
            let pointSize = font.map { String(format: "%.3f", $0.pointSize) } ?? "nil"
            let traits = font?.fontDescriptor.symbolicTraits.rawValue ?? 0
            signatures.insert("\(foreground)|\(background)|\(fontName)|\(pointSize)|\(traits)")
        }
        return signatures
    }

    private func colorSignature(_ color: NSColor?) -> String {
        guard let color = color?.usingColorSpace(.deviceRGB) else { return "nil" }
        return String(
            format: "%.4f-%.4f-%.4f-%.4f",
            color.redComponent,
            color.greenComponent,
            color.blueComponent,
            color.alphaComponent
        )
    }

    private func colorsEqual(_ lhs: NSColor, _ rhs: NSColor) -> Bool {
        colorSignature(lhs) == colorSignature(rhs)
    }

    private struct EditorHarness {
        let coordinator: CodeEditorView.Coordinator
        let storage: NSTextStorage
        let textView: NSTextView
    }
}
