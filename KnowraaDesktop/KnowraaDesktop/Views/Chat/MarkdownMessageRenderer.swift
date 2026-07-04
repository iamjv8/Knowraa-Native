import SwiftUI

enum MarkdownBlock: Identifiable {
    case heading(level: Int, text: String)
    case paragraph(text: String)
    case bulletList(items: [String])
    case numberedList(items: [String])

    var id: String {
        switch self {
        case .heading(let level, let text):
            return "h\(level)-\(text)"
        case .paragraph(let text):
            return "p-\(text.prefix(40))"
        case .bulletList(let items):
            return "ul-\(items.count)-\(items.first ?? "")"
        case .numberedList(let items):
            return "ol-\(items.count)-\(items.first ?? "")"
        }
    }
}

enum MarkdownBlockParser {
    static func blocks(from content: String) -> [MarkdownBlock] {
        let lines = content.components(separatedBy: .newlines)
        var result: [MarkdownBlock] = []
        var index = 0

        while index < lines.count {
            let line = lines[index]
            let trimmed = line.trimmingCharacters(in: .whitespaces)

            if trimmed.isEmpty {
                index += 1
                continue
            }

            if let level = headingLevel(for: trimmed) {
                result.append(.heading(level: level, text: headingText(trimmed, level: level)))
                index += 1
                continue
            }

            if trimmed.hasPrefix("- ") || trimmed.hasPrefix("* ") {
                var items: [String] = []
                while index < lines.count {
                    let itemLine = lines[index].trimmingCharacters(in: .whitespaces)
                    guard itemLine.hasPrefix("- ") || itemLine.hasPrefix("* ") else {
                        break
                    }
                    items.append(String(itemLine.dropFirst(2)).trimmingCharacters(in: .whitespaces))
                    index += 1
                }
                result.append(.bulletList(items: items))
                continue
            }

            if let numbered = numberedListItem(trimmed) {
                var items: [String] = [numbered]
                index += 1
                while index < lines.count {
                    let itemLine = lines[index].trimmingCharacters(in: .whitespaces)
                    guard let next = numberedListItem(itemLine) else {
                        break
                    }
                    items.append(next)
                    index += 1
                }
                result.append(.numberedList(items: items))
                continue
            }

            var paragraphLines: [String] = [line]
            index += 1
            while index < lines.count {
                let next = lines[index].trimmingCharacters(in: .whitespaces)
                if next.isEmpty
                    || headingLevel(for: next) != nil
                    || next.hasPrefix("- ")
                    || next.hasPrefix("* ")
                    || numberedListItem(next) != nil {
                    break
                }
                paragraphLines.append(lines[index])
                index += 1
            }
            result.append(.paragraph(text: paragraphLines.joined(separator: "\n")))
        }

        return result
    }

    private static func headingLevel(for line: String) -> Int? {
        if line.hasPrefix("### ") { return 3 }
        if line.hasPrefix("## ") { return 2 }
        if line.hasPrefix("# ") { return 1 }
        return nil
    }

    private static func headingText(_ line: String, level: Int) -> String {
        let prefixCount = level + 1
        return String(line.dropFirst(prefixCount)).trimmingCharacters(in: .whitespaces)
    }

    private static func numberedListItem(_ line: String) -> String? {
        guard let match = line.firstMatch(of: /^\d+\.\s+(.+)$/) else {
            return nil
        }
        return String(match.1)
    }
}

enum InlineMarkdown {
    static func attributedString(from text: String) -> AttributedString {
        var options = AttributedString.MarkdownParsingOptions()
        options.interpretedSyntax = .inlineOnlyPreservingWhitespace
        options.allowsExtendedAttributes = true

        if let parsed = try? AttributedString(markdown: text, options: options) {
            return styled(parsed)
        }

        return styled(AttributedString(text))
    }

    private static func styled(_ attributed: AttributedString) -> AttributedString {
        var result = attributed

        for run in result.runs {
            let range = run.range
            let isBold = run.inlinePresentationIntent?.contains(.stronglyEmphasized) == true
            let isCode = run.inlinePresentationIntent?.contains(.code) == true

            if isCode {
                result[range].font = .knowraaMonoSm
                result[range].foregroundColor = .knowraaTeal
                result[range].backgroundColor = Color.knowraaCard
            } else if isBold {
                result[range].font = .knowraaBodyLg.weight(.semibold)
                result[range].foregroundColor = .textPrimary
            } else {
                result[range].font = .knowraaBodyLg
                result[range].foregroundColor = .textPrimary
            }
        }

        return result
    }
}

struct MarkdownMessageView: View {
    let content: String

    private var blocks: [MarkdownBlock] {
        MarkdownBlockParser.blocks(from: content)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: KnowraaSpacing.md) {
            if blocks.isEmpty {
                inlineText(content)
            } else {
                ForEach(blocks) { block in
                    blockView(block)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder
    private func blockView(_ block: MarkdownBlock) -> some View {
        switch block {
        case .heading(let level, let text):
            inlineText(text)
                .font(headingFont(level))
                .foregroundStyle(Color.textPrimary)
                .padding(.top, level == 1 ? KnowraaSpacing.xs : 0)

        case .paragraph(let text):
            inlineText(text)
                .lineSpacing(6)

        case .bulletList(let items):
            VStack(alignment: .leading, spacing: KnowraaSpacing.sm) {
                ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                    HStack(alignment: .top, spacing: KnowraaSpacing.sm) {
                        Text("•")
                            .font(.knowraaBodyLg)
                            .foregroundStyle(Color.knowraaTeal)
                            .frame(width: 12, alignment: .center)
                            .padding(.top, 1)

                        inlineText(item)
                            .lineSpacing(4)
                    }
                }
            }

        case .numberedList(let items):
            VStack(alignment: .leading, spacing: KnowraaSpacing.sm) {
                ForEach(Array(items.enumerated()), id: \.offset) { index, item in
                    HStack(alignment: .top, spacing: KnowraaSpacing.sm) {
                        Text("\(index + 1).")
                            .font(.knowraaBodyMd.weight(.medium))
                            .foregroundStyle(Color.textMuted)
                            .frame(minWidth: 20, alignment: .trailing)
                            .padding(.top, 1)

                        inlineText(item)
                            .lineSpacing(4)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func inlineText(_ text: String) -> some View {
        Text(InlineMarkdown.attributedString(from: text))
            .textSelection(.enabled)
    }

    private func headingFont(_ level: Int) -> Font {
        switch level {
        case 1:
            return .knowraaSectionTitle
        case 2:
            return .knowraaCardTitle.weight(.semibold)
        default:
            return .knowraaBodyLg.weight(.semibold)
        }
    }
}
