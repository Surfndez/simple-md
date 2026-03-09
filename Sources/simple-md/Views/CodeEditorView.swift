import AppKit
import SwiftUI

struct CodeEditorView: NSViewRepresentable {
    @Binding var text: String
    let kind: DocumentKind
    let tokens: ThemeTokens
    let darkMode: Bool
    let palette: AppPalette
    let onChange: (String) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    func makeNSView(context: Context) -> NSScrollView {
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
        textView.isRichText = false
        textView.isAutomaticQuoteSubstitutionEnabled = false
        textView.isAutomaticDashSubstitutionEnabled = false
        textView.isAutomaticTextReplacementEnabled = false
        textView.isAutomaticSpellingCorrectionEnabled = false
        textView.isContinuousSpellCheckingEnabled = false
        textView.smartInsertDeleteEnabled = false
        textView.usesFindPanel = true
        textView.allowsUndo = true
        textView.isHorizontallyResizable = true
        textView.isVerticallyResizable = true
        textView.autoresizingMask = [.width]
        textView.textContainerInset = NSSize(width: 8, height: 8)
        textView.font = .monospacedSystemFont(ofSize: 13, weight: .regular)
        textView.delegate = context.coordinator

        let scrollView = NSScrollView()
        scrollView.borderType = .noBorder
        scrollView.hasVerticalScroller = true
        scrollView.hasHorizontalScroller = true
        scrollView.autohidesScrollers = true
        scrollView.drawsBackground = false
        scrollView.documentView = textView

        context.coordinator.updateEditor(
            to: textView,
            storage: storage,
            text: text,
            kind: kind,
            tokens: tokens,
            darkMode: darkMode,
            palette: palette
        )
        return scrollView
    }

    func updateNSView(_ nsView: NSScrollView, context: Context) {
        guard let textView = nsView.documentView as? NSTextView,
              let storage = textView.textStorage else {
            return
        }

        context.coordinator.parent = self
        context.coordinator.updateEditor(
            to: textView,
            storage: storage,
            text: text,
            kind: kind,
            tokens: tokens,
            darkMode: darkMode,
            palette: palette
        )
    }

    @MainActor
    final class Coordinator: NSObject, NSTextViewDelegate {
        var parent: CodeEditorView
        private var isProgrammaticChange = false

        init(_ parent: CodeEditorView) {
            self.parent = parent
        }

        func updateEditor(
            to textView: NSTextView,
            storage: NSTextStorage,
            text: String,
            kind: DocumentKind,
            tokens: ThemeTokens,
            darkMode _: Bool,
            palette _: AppPalette
        ) {
            let presentation = EditorPresentation.make(for: kind)
            let editorTextColor = NSColor(tokens.editorText)

            configureLayout(for: presentation, textView: textView)
            textView.backgroundColor = NSColor(tokens.editorBackground)
            textView.insertionPointColor = editorTextColor
            textView.textColor = editorTextColor
            textView.font = editorFont
            textView.typingAttributes = plainTextAttributes(textColor: editorTextColor)

            applyTextIfNeeded(
                text,
                to: textView,
                storage: storage,
                textColor: editorTextColor,
                forceRefresh: needsPlainTextRestyle(in: textView, textColor: editorTextColor)
            )
        }

        func textDidChange(_ notification: Notification) {
            guard !isProgrammaticChange,
                  let textView = notification.object as? NSTextView else {
                return
            }
            parent.onChange(textView.string)
        }

        private func plainTextAttributes(textColor: NSColor) -> [NSAttributedString.Key: Any] {
            [
                .font: editorFont,
                .foregroundColor: textColor
            ]
        }

        private var editorFont: NSFont {
            .monospacedSystemFont(ofSize: 13, weight: .regular)
        }

        private func configureLayout(for presentation: EditorPresentation, textView: NSTextView) {
            let maxSize = NSSize(
                width: CGFloat.greatestFiniteMagnitude,
                height: CGFloat.greatestFiniteMagnitude
            )

            textView.minSize = .zero
            textView.maxSize = maxSize
            textView.isVerticallyResizable = true
            textView.isHorizontallyResizable = !presentation.wrapsLines
            textView.autoresizingMask = presentation.wrapsLines ? [.width] : [.height]

            if let container = textView.textContainer {
                container.widthTracksTextView = presentation.wrapsLines
                container.heightTracksTextView = false
                container.containerSize = presentation.wrapsLines
                    ? NSSize(width: textView.bounds.width, height: CGFloat.greatestFiniteMagnitude)
                    : maxSize
                container.lineFragmentPadding = 0
            }

            textView.enclosingScrollView?.hasHorizontalScroller = presentation.showsHorizontalScroller
        }

        private func applyTextIfNeeded(
            _ text: String,
            to textView: NSTextView,
            storage: NSTextStorage,
            textColor: NSColor,
            forceRefresh: Bool
        ) {
            guard forceRefresh || textView.string != text else { return }
            let attributed = NSAttributedString(string: text, attributes: plainTextAttributes(textColor: textColor))
            applyAttributedText(attributed, to: textView, storage: storage)
        }

        private func applyAttributedText(
            _ attributed: NSAttributedString,
            to textView: NSTextView,
            storage: NSTextStorage
        ) {
            let selection = clampedSelection(textView.selectedRange(), maxLength: attributed.length)
            let scrollOrigin = textView.enclosingScrollView?.contentView.bounds.origin

            isProgrammaticChange = true
            storage.setAttributedString(attributed)
            textView.setSelectedRange(selection)
            isProgrammaticChange = false

            restoreScrollPosition(scrollOrigin, in: textView)
        }

        private func needsPlainTextRestyle(
            in textView: NSTextView,
            textColor: NSColor
        ) -> Bool {
            guard let storage = textView.textStorage,
                  storage.length > 0 else {
                return false
            }

            let attributes = storage.attributes(at: 0, effectiveRange: nil)
            let currentColor = attributes[.foregroundColor] as? NSColor
            let currentFont = attributes[.font] as? NSFont
            return !colorsMatch(currentColor, textColor) || !fontsMatch(currentFont, editorFont)
        }

        private func clampedSelection(_ selection: NSRange, maxLength: Int) -> NSRange {
            let lowerBound = max(0, min(selection.location, maxLength))
            let remainingLength = maxLength - lowerBound
            let length = max(0, min(selection.length, remainingLength))
            return NSRange(location: lowerBound, length: length)
        }

        private func colorsMatch(_ lhs: NSColor?, _ rhs: NSColor) -> Bool {
            guard let lhs else { return false }
            return lhs.usingColorSpace(.deviceRGB)?.isEqual(rhs.usingColorSpace(.deviceRGB)) ?? lhs.isEqual(rhs)
        }

        private func fontsMatch(_ lhs: NSFont?, _ rhs: NSFont) -> Bool {
            guard let lhs else { return false }
            return lhs.fontName == rhs.fontName && abs(lhs.pointSize - rhs.pointSize) < 0.001
        }

        private func restoreScrollPosition(_ origin: NSPoint?, in textView: NSTextView) {
            guard let origin, let scrollView = textView.enclosingScrollView else { return }
            scrollView.contentView.scroll(to: origin)
            scrollView.reflectScrolledClipView(scrollView.contentView)
        }
    }
}
