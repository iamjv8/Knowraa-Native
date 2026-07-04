import Foundation

enum MessageContentSanitizer {
    private static let thinkingPatterns = [
        #/(?is)<think>.*?<\/redacted_thinking>/#,
        #/(?is)<think>.*?<\/think>/#,
    ]

    private static let answerMarkers = [
        "**Answer:**",
        "**Details:**",
        "FINAL ANSWER:",
        "Answer:",
    ]

    private static let thinkingSectionMarkers = [
        "Thinking Process",
        "Analyze the Request",
        "Analyze the Context",
        "Final Review against Constraints",
        "Strict Rules:",
        "Suggested format:",
        "Suggested Format:",
        "Role: Knowraa",
    ]

    private static let promptEchoMarkers = [
        "\nCONTEXT:",
        "\nQUESTION:",
        "\nFINAL ANSWER:",
    ]

    static func clean(_ content: String) -> String {
        guard !content.isEmpty else {
            return ""
        }

        var text = content
        for pattern in thinkingPatterns {
            text = text.replacing(pattern, with: "")
        }

        for marker in answerMarkers {
            if let range = text.range(of: marker, options: .caseInsensitive) {
                text = String(text[range.upperBound...]).trimmingCharacters(in: .whitespacesAndNewlines)
                break
            }
        }

        for echo in promptEchoMarkers {
            if let range = text.range(of: echo) {
                text = String(text[..<range.lowerBound])
            }
        }

        text = dropLeadingThinkingSections(text)
        return text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    static func hasVisibleContent(_ content: String) -> Bool {
        !clean(content).isEmpty
    }

    private static func dropLeadingThinkingSections(_ text: String) -> String {
        var output: [String] = []
        var skipping = true

        for line in text.components(separatedBy: .newlines) {
            let stripped = line.trimmingCharacters(in: .whitespacesAndNewlines)

            if skipping {
                if stripped.isEmpty {
                    continue
                }

                if thinkingSectionMarkers.contains(where: { stripped.localizedCaseInsensitiveContains($0) }) {
                    continue
                }

                if stripped.range(of: #"^[1-5]\."#, options: .regularExpression) != nil,
                   ["Analyze", "Review", "Thinking"].contains(where: { stripped.contains($0) }) {
                    continue
                }

                skipping = false
            }

            output.append(line)
        }

        return output.joined(separator: "\n")
    }
}
