import AppKit
import Foundation

@MainActor
struct ExportService {
    private let renderer = MarkdownRenderService()

    func exportHTML(markdown: String, darkMode: Bool, palette: AppPalette, to url: URL) throws {
        let html = renderer.html(from: markdown, darkMode: darkMode, palette: palette)
        try html.write(to: url, atomically: true, encoding: .utf8)
    }

    func exportPDF(markdown: String, darkMode: Bool, palette: AppPalette, to url: URL) throws {
        let html = renderer.html(from: markdown, darkMode: darkMode, palette: palette)
        let htmlData = Data(html.utf8)
        let attributed = try NSAttributedString(
            data: htmlData,
            options: [
                .documentType: NSAttributedString.DocumentType.html,
                .characterEncoding: String.Encoding.utf8.rawValue
            ],
            documentAttributes: nil
        )
        let paperWidth: CGFloat = 720
        let paperHeight: CGFloat = 1_024

        let textView = NSTextView(frame: NSRect(x: 0, y: 0, width: paperWidth, height: paperHeight))
        textView.isEditable = false
        textView.textContainerInset = NSSize(width: 24, height: 24)
        textView.textStorage?.setAttributedString(attributed)
        textView.layoutManager?.ensureLayout(for: textView.textContainer!)
        let usedRect = textView.layoutManager?.usedRect(for: textView.textContainer!) ?? .zero
        let targetHeight = max(paperHeight, usedRect.height + 64)
        textView.frame = NSRect(x: 0, y: 0, width: paperWidth, height: targetHeight)

        let pdfData = textView.dataWithPDF(inside: textView.bounds)
        try pdfData.write(to: url, options: .atomic)
    }
}
