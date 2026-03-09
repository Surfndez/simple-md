import Foundation

struct MarkdownRenderService {
    func html(from markdown: String, darkMode: Bool, palette: AppPalette) -> String {
        let htmlBody = markdownBodyHTML(from: markdown)
        let css = previewCSS(darkMode: darkMode, palette: palette)
        return """
        <!DOCTYPE html>
        <html>
        <head>
        <meta charset="utf-8">
        <meta name="viewport" content="width=device-width, initial-scale=1">
        <style>\(css)</style>
        </head>
        <body>
        <article>
        \(htmlBody)
        </article>
        </body>
        </html>
        """
    }

    private func markdownBodyHTML(from markdown: String) -> String {
        let normalized = markdown.replacingOccurrences(of: "\r\n", with: "\n")
        let lines = normalized.components(separatedBy: "\n")

        var output: [String] = []
        var paragraphBuffer: [String] = []
        var listMode: ListMode = .none
        var inBlockquote = false
        var inCodeBlock = false
        var codeLanguage: String?
        var codeLines: [String] = []

        var index = 0
        while index < lines.count {
            let line = lines[index]
            let trimmed = line.trimmingCharacters(in: .whitespaces)

            if inCodeBlock {
                if trimmed.hasPrefix("```") {
                    flushCodeBlock(&output, lines: codeLines, language: codeLanguage)
                    inCodeBlock = false
                    codeLines.removeAll()
                    codeLanguage = nil
                } else {
                    codeLines.append(line)
                }
                index += 1
                continue
            }

            if trimmed.hasPrefix("```") {
                flushParagraph(&output, buffer: &paragraphBuffer)
                closeList(&output, mode: &listMode)
                closeBlockquote(&output, inBlockquote: &inBlockquote)
                codeLanguage = String(trimmed.dropFirst(3)).trimmingCharacters(in: .whitespaces)
                inCodeBlock = true
                index += 1
                continue
            }

            if trimmed.isEmpty {
                flushParagraph(&output, buffer: &paragraphBuffer)
                closeList(&output, mode: &listMode)
                closeBlockquote(&output, inBlockquote: &inBlockquote)
                index += 1
                continue
            }

            if let table = parseTable(from: lines, startAt: index) {
                flushParagraph(&output, buffer: &paragraphBuffer)
                closeList(&output, mode: &listMode)
                closeBlockquote(&output, inBlockquote: &inBlockquote)
                output.append(table.html)
                index = table.nextIndex
                continue
            }

            if let heading = parseHeading(from: trimmed) {
                flushParagraph(&output, buffer: &paragraphBuffer)
                closeList(&output, mode: &listMode)
                closeBlockquote(&output, inBlockquote: &inBlockquote)
                output.append("<h\(heading.level)>\(inlineHTML(heading.text))</h\(heading.level)>")
                index += 1
                continue
            }

            if let unordered = parseUnorderedListItem(from: trimmed) {
                flushParagraph(&output, buffer: &paragraphBuffer)
                if listMode == .ordered {
                    closeList(&output, mode: &listMode)
                }
                if listMode != .unordered {
                    output.append("<ul>")
                    listMode = .unordered
                }
                output.append("<li>\(inlineHTML(unordered))</li>")
                index += 1
                continue
            }

            if let ordered = parseOrderedListItem(from: trimmed) {
                flushParagraph(&output, buffer: &paragraphBuffer)
                if listMode == .unordered {
                    closeList(&output, mode: &listMode)
                }
                if listMode != .ordered {
                    output.append("<ol>")
                    listMode = .ordered
                }
                output.append("<li>\(inlineHTML(ordered))</li>")
                index += 1
                continue
            }

            if trimmed.hasPrefix(">") {
                flushParagraph(&output, buffer: &paragraphBuffer)
                closeList(&output, mode: &listMode)
                if !inBlockquote {
                    output.append("<blockquote>")
                    inBlockquote = true
                }
                let quote = trimmed.dropFirst().trimmingCharacters(in: .whitespaces)
                output.append("<p>\(inlineHTML(String(quote)))</p>")
                index += 1
                continue
            } else {
                closeBlockquote(&output, inBlockquote: &inBlockquote)
            }

            if isHorizontalRule(trimmed) {
                flushParagraph(&output, buffer: &paragraphBuffer)
                closeList(&output, mode: &listMode)
                output.append("<hr>")
                index += 1
                continue
            }

            if isRawHTMLLine(trimmed) {
                flushParagraph(&output, buffer: &paragraphBuffer)
                closeList(&output, mode: &listMode)
                output.append(trimmed)
                index += 1
                continue
            }

            closeList(&output, mode: &listMode)
            paragraphBuffer.append(trimmed)
            index += 1
        }

        if inCodeBlock {
            flushCodeBlock(&output, lines: codeLines, language: codeLanguage)
        }
        flushParagraph(&output, buffer: &paragraphBuffer)
        closeList(&output, mode: &listMode)
        closeBlockquote(&output, inBlockquote: &inBlockquote)
        return output.joined(separator: "\n")
    }

    private func flushParagraph(_ output: inout [String], buffer: inout [String]) {
        guard !buffer.isEmpty else { return }
        let paragraph = buffer.joined(separator: " ")
        output.append("<p>\(inlineHTML(paragraph))</p>")
        buffer.removeAll()
    }

    private func flushCodeBlock(
        _ output: inout [String],
        lines: [String],
        language: String?
    ) {
        let rawLanguage = language?.trimmingCharacters(in: .whitespacesAndNewlines)
        let languageClass = rawLanguage.flatMap { language in
            guard !language.isEmpty else { return nil }
            return " language-\(escapeAttribute(language))"
        } ?? ""
        let content = lines.joined(separator: "\n")

        output.append(
            "<pre class=\"code-block\"><code class=\"code-block__content\(languageClass)\">\(escapeHTML(content))</code></pre>"
        )
    }

    private func closeList(_ output: inout [String], mode: inout ListMode) {
        switch mode {
        case .none:
            break
        case .unordered:
            output.append("</ul>")
        case .ordered:
            output.append("</ol>")
        }
        mode = .none
    }

    private func closeBlockquote(_ output: inout [String], inBlockquote: inout Bool) {
        guard inBlockquote else { return }
        output.append("</blockquote>")
        inBlockquote = false
    }

    private func parseHeading(from line: String) -> (level: Int, text: String)? {
        let hashes = line.prefix { $0 == "#" }
        guard (1...6).contains(hashes.count) else { return nil }
        let rest = line.dropFirst(hashes.count).trimmingCharacters(in: .whitespaces)
        guard !rest.isEmpty else { return nil }
        return (hashes.count, rest)
    }

    private func parseUnorderedListItem(from line: String) -> String? {
        let markers = ["- ", "* ", "+ "]
        for marker in markers where line.hasPrefix(marker) {
            return String(line.dropFirst(marker.count))
        }
        return nil
    }

    private func parseOrderedListItem(from line: String) -> String? {
        guard let dotIndex = line.firstIndex(of: ".") else { return nil }
        let numberPart = line[..<dotIndex]
        guard !numberPart.isEmpty, numberPart.allSatisfy(\.isNumber) else { return nil }
        let afterDot = line[line.index(after: dotIndex)...]
        guard afterDot.first == " " else { return nil }
        return String(afterDot.dropFirst())
    }

    private func isHorizontalRule(_ line: String) -> Bool {
        let trimmed = line.replacingOccurrences(of: " ", with: "")
        return trimmed == "---" || trimmed == "***" || trimmed == "___"
    }

    private func isRawHTMLLine(_ line: String) -> Bool {
        line.hasPrefix("<") && line.hasSuffix(">") && !line.contains("```")
    }

    private func parseTable(from lines: [String], startAt start: Int) -> (html: String, nextIndex: Int)? {
        guard start + 1 < lines.count else { return nil }
        let headerLine = lines[start].trimmingCharacters(in: .whitespaces)
        let separatorLine = lines[start + 1].trimmingCharacters(in: .whitespaces)

        guard headerLine.contains("|"), isTableSeparator(separatorLine) else {
            return nil
        }

        let headers = splitTableCells(headerLine)
        guard !headers.isEmpty else { return nil }

        var bodyRows: [[String]] = []
        var index = start + 2
        while index < lines.count {
            let candidate = lines[index].trimmingCharacters(in: .whitespaces)
            if candidate.isEmpty || !candidate.contains("|") {
                break
            }
            let row = splitTableCells(candidate)
            if row.isEmpty {
                break
            }
            bodyRows.append(row)
            index += 1
        }

        var html: [String] = []
        html.append("<table>")
        html.append("<thead><tr>")
        for header in headers {
            html.append("<th>\(inlineHTML(header))</th>")
        }
        html.append("</tr></thead>")

        if !bodyRows.isEmpty {
            html.append("<tbody>")
            for row in bodyRows {
                html.append("<tr>")
                for cell in row {
                    html.append("<td>\(inlineHTML(cell))</td>")
                }
                html.append("</tr>")
            }
            html.append("</tbody>")
        }
        html.append("</table>")

        return (html.joined(), index)
    }

    private func isTableSeparator(_ line: String) -> Bool {
        let cells = splitTableCells(line)
        guard !cells.isEmpty else { return false }
        return cells.allSatisfy { cell in
            let trimmed = cell.replacingOccurrences(of: " ", with: "")
            guard trimmed.count >= 3 else { return false }
            return trimmed.allSatisfy { $0 == "-" || $0 == ":" }
        }
    }

    private func splitTableCells(_ line: String) -> [String] {
        var value = line
        if value.hasPrefix("|") { value.removeFirst() }
        if value.hasSuffix("|") { value.removeLast() }
        return value
            .split(separator: "|", omittingEmptySubsequences: false)
            .map { String($0).trimmingCharacters(in: .whitespaces) }
    }

    private func inlineHTML(_ text: String) -> String {
        let escaped = escapeHTML(text)
        let tokenizedCode = tokenizeCodeSpans(escaped)
        let withImages = replacing(
            pattern: #"\!\[([^\]]*)\]\(([^)\s]+)\)"#,
            in: tokenizedCode.text
        ) { match in
            let alt = escapeAttribute(match[1])
            let src = escapeAttribute(match[2])
            return "<img alt=\"\(alt)\" src=\"\(src)\">"
        }
        let withLinks = replacing(
            pattern: #"\[([^\]]+)\]\(([^)\s]+)\)"#,
            in: withImages
        ) { match in
            let label = match[1]
            let href = escapeAttribute(match[2])
            return "<a href=\"\(href)\">\(label)</a>"
        }
        let withBold = replacing(pattern: #"\*\*(.+?)\*\*"#, in: withLinks) { "<strong>\($0[1])</strong>" }
        let withStrike = replacing(pattern: #"~~(.+?)~~"#, in: withBold) { "<del>\($0[1])</del>" }
        let withEmphasis = replacing(pattern: #"(?<!\*)\*(?!\s)(.+?)(?<!\s)\*"#, in: withStrike) { "<em>\($0[1])</em>" }
        return untokenizeCodeSpans(withEmphasis, tokens: tokenizedCode.tokens)
    }

    private func tokenizeCodeSpans(_ text: String) -> (text: String, tokens: [String: String]) {
        let pattern = #"`([^`]+)`"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else {
            return (text, [:])
        }

        let range = NSRange(text.startIndex..<text.endIndex, in: text)
        let matches = regex.matches(in: text, options: [], range: range).reversed()
        var mutable = text
        var tokens: [String: String] = [:]
        var counter = 0
        for match in matches {
            guard match.numberOfRanges > 1, let codeRange = Range(match.range(at: 1), in: mutable), let fullRange = Range(match.range, in: mutable) else {
                continue
            }
            let token = "%%CODETOKEN\(counter)%%"
            let html = "<code class=\"inline-code\">\(String(mutable[codeRange]))</code>"
            tokens[token] = html
            mutable.replaceSubrange(fullRange, with: token)
            counter += 1
        }
        return (mutable, tokens)
    }

    private func untokenizeCodeSpans(_ text: String, tokens: [String: String]) -> String {
        var output = text
        for (token, html) in tokens {
            output = output.replacingOccurrences(of: token, with: html)
        }
        return output
    }

    private func replacing(pattern: String, in text: String, transform: ([String]) -> String) -> String {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.dotMatchesLineSeparators]) else {
            return text
        }

        var mutable = text
        let all = NSRange(mutable.startIndex..<mutable.endIndex, in: mutable)
        let matches = regex.matches(in: mutable, options: [], range: all).reversed()
        for match in matches {
            var groups: [String] = []
            for index in 0..<match.numberOfRanges {
                if let range = Range(match.range(at: index), in: mutable) {
                    groups.append(String(mutable[range]))
                } else {
                    groups.append("")
                }
            }
            if let fullRange = Range(match.range, in: mutable) {
                mutable.replaceSubrange(fullRange, with: transform(groups))
            }
        }
        return mutable
    }

    private func previewCSS(darkMode: Bool, palette: AppPalette) -> String {
        let background: String
        let text: String
        let panel: String
        let border: String
        let code: String
        let link: String

        switch (palette, darkMode) {
        case (.default, false):
            background = "#F5F7F8"
            text = "#202428"
            panel = "rgba(255,255,255,0.72)"
            border = "rgba(15,23,42,0.12)"
            code = "#EEF3FF"
            link = "#1662D4"
        case (.default, true):
            background = "#111315"
            text = "#E6EBEF"
            panel = "rgba(255,255,255,0.06)"
            border = "rgba(255,255,255,0.14)"
            code = "#1E2430"
            link = "#9BC6FF"
        case (.calm, false):
            background = "#EBE4DA"
            text = "#1F2524"
            panel = "rgba(243,237,228,0.86)"
            border = "rgba(59,78,75,0.24)"
            code = "#DDE5E1"
            link = "#2E5C56"
        case (.calm, true):
            background = "#1A1E1D"
            text = "#E6E8E2"
            panel = "rgba(255,255,255,0.08)"
            border = "rgba(177,195,187,0.22)"
            code = "#242C2A"
            link = "#9EC4BE"
        case (.vscodeClassic, false):
            background = "#F3F3F3"
            text = "#1E1E1E"
            panel = "rgba(255,255,255,0.80)"
            border = "rgba(0,0,0,0.16)"
            code = "#EFEFEF"
            link = "#007ACC"
        case (.vscodeClassic, true):
            background = "#1E1E1E"
            text = "#D4D4D4"
            panel = "rgba(255,255,255,0.08)"
            border = "rgba(255,255,255,0.16)"
            code = "#252526"
            link = "#4FC1FF"
        case (.github, false):
            background = "#F6F8FA"
            text = "#24292F"
            panel = "rgba(255,255,255,0.86)"
            border = "rgba(31,35,40,0.16)"
            code = "#F6F8FA"
            link = "#0969DA"
        case (.github, true):
            background = "#0D1117"
            text = "#C9D1D9"
            panel = "rgba(22,27,34,0.74)"
            border = "rgba(139,148,158,0.32)"
            code = "#161B22"
            link = "#58A6FF"
        case (.one, false):
            background = "#FAFAFA"
            text = "#383A42"
            panel = "rgba(255,255,255,0.82)"
            border = "rgba(56,58,66,0.20)"
            code = "#E5E7EB"
            link = "#4078F2"
        case (.one, true):
            background = "#282C34"
            text = "#ABB2BF"
            panel = "rgba(255,255,255,0.09)"
            border = "rgba(255,255,255,0.16)"
            code = "#21252B"
            link = "#61AFEF"
        case (.solarized, false):
            background = "#FDF6E3"
            text = "#657B83"
            panel = "rgba(253,246,227,0.86)"
            border = "rgba(101,123,131,0.26)"
            code = "#EEE8D5"
            link = "#268BD2"
        case (.solarized, true):
            background = "#002B36"
            text = "#93A1A1"
            panel = "rgba(7,54,66,0.76)"
            border = "rgba(147,161,161,0.28)"
            code = "#073642"
            link = "#2AA198"
        case (.nord, false):
            background = "#ECEFF4"
            text = "#2E3440"
            panel = "rgba(236,239,244,0.86)"
            border = "rgba(46,52,64,0.22)"
            code = "#E5E9F0"
            link = "#5E81AC"
        case (.nord, true):
            background = "#2E3440"
            text = "#D8DEE9"
            panel = "rgba(59,66,82,0.78)"
            border = "rgba(216,222,233,0.24)"
            code = "#3B4252"
            link = "#88C0D0"
        case (.dracula, false):
            background = "#F8F8F2"
            text = "#282A36"
            panel = "rgba(248,248,242,0.86)"
            border = "rgba(40,42,54,0.22)"
            code = "#ECECF7"
            link = "#6272A4"
        case (.dracula, true):
            background = "#282A36"
            text = "#F8F8F2"
            panel = "rgba(68,71,90,0.76)"
            border = "rgba(248,248,242,0.24)"
            code = "#44475A"
            link = "#8BE9FD"
        case (.monokai, false):
            background = "#F8F8F2"
            text = "#272822"
            panel = "rgba(248,248,242,0.86)"
            border = "rgba(39,40,34,0.22)"
            code = "#EFEFE7"
            link = "#0F76D1"
        case (.monokai, true):
            background = "#272822"
            text = "#F8F8F2"
            panel = "rgba(62,61,50,0.76)"
            border = "rgba(248,248,242,0.24)"
            code = "#3E3D32"
            link = "#66D9EF"
        case (.catppuccin, false):
            background = "#EFF1F5"
            text = "#4C4F69"
            panel = "rgba(239,241,245,0.88)"
            border = "rgba(76,79,105,0.22)"
            code = "#E6E9EF"
            link = "#1E66F5"
        case (.catppuccin, true):
            background = "#1E1E2E"
            text = "#E4E4EF"
            panel = "rgba(49,50,68,0.76)"
            border = "rgba(228,228,239,0.22)"
            code = "#313244"
            link = "#89B4FA"
        }

        return """
        :root {
          color-scheme: \(darkMode ? "dark" : "light");
        }
        body {
          margin: 0;
          padding: 24px;
          background: linear-gradient(160deg, \(background), rgba(120,155,190,0.12));
          color: \(text);
          font-family: -apple-system, BlinkMacSystemFont, "SF Pro Text", sans-serif;
          line-height: 1.6;
        }
        article {
          max-width: 980px;
          margin: 0 auto;
          background: \(panel);
          color: \(text);
          backdrop-filter: blur(16px);
          border: 1px solid \(border);
          border-radius: 16px;
          padding: 28px;
          box-sizing: border-box;
        }
        article p,
        article li,
        article blockquote,
        article h1,
        article h2,
        article h3,
        article h4,
        article h5,
        article h6,
        article th,
        article td {
          color: \(text);
          -webkit-text-fill-color: \(text);
        }
        pre, code {
          font-family: "SF Mono", ui-monospace, Menlo, monospace;
        }
        pre.code-block {
          background: \(code);
          border: 1px solid \(border);
          border-radius: 10px;
          padding: 12px;
          overflow-x: auto;
        }
        pre.code-block code {
          display: block;
          background: transparent;
          color: inherit;
          padding: 0;
          border-radius: 0;
        }
        code.inline-code {
          background: \(code);
          color: \(text);
          border-radius: 6px;
          padding: 1px 5px;
        }
        table {
          border-collapse: collapse;
          width: 100%;
          margin: 12px 0;
        }
        th, td {
          border: 1px solid \(border);
          padding: 8px 10px;
          text-align: left;
        }
        a {
          color: \(link);
        }
        img {
          max-width: 100%;
        }
        blockquote {
          margin: 12px 0;
          padding: 8px 14px;
          border-left: 3px solid \(link);
          background: \(panel);
          border-radius: 8px;
        }
        """
    }

    private func escapeHTML(_ string: String) -> String {
        string
            .replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
    }

    private func escapeAttribute(_ string: String) -> String {
        escapeHTML(string).replacingOccurrences(of: "\"", with: "&quot;")
    }
}

private enum ListMode {
    case none
    case unordered
    case ordered
}
