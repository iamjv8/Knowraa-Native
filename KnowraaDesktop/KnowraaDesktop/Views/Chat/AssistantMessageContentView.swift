import SwiftUI

struct AssistantMessageContentView: View {
    let content: String
    let sources: [Source]
    let streaming: Bool
    let onCitationTap: (Int) -> Void

    private var displayContent: String {
        MessageContentSanitizer.clean(content)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: KnowraaSpacing.md) {
            if displayContent.isEmpty {
                EmptyView()
            } else {
                MarkdownMessageView(content: displayContent)

                if streaming {
                    StreamingCursorView()
                        .padding(.top, KnowraaSpacing.xs)
                }

                if !streaming, !sources.isEmpty {
                    citationRow
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var citationRow: some View {
        HStack(spacing: KnowraaSpacing.sm) {
            Text("Sources")
                .font(.knowraaCaption)
                .foregroundStyle(Color.textMuted)

            ForEach(Array(sources.enumerated()), id: \.offset) { index, _ in
                CitationBadgeView(index: index + 1) {
                    onCitationTap(index + 1)
                }
            }
        }
        .padding(.top, KnowraaSpacing.xs)
    }
}
