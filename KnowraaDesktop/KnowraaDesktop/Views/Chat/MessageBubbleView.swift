import SwiftUI

struct MessageBubbleView: View {
    let message: Message

    @Environment(ChatStore.self) private var chatStore

    var body: some View {
        Group {
            switch message.role {
            case .user:
                userBubble
            case .assistant:
                assistantMessage
            }
        }
        .frame(maxWidth: .infinity, alignment: message.role == .user ? .trailing : .leading)
        .transition(.asymmetric(
            insertion: .opacity.combined(with: .offset(y: 6)),
            removal: .opacity
        ))
    }

    private var userBubble: some View {
        HStack {
            Spacer(minLength: MessageBubbleMetrics.userLeadingSpacer)

            Text(message.content)
                .font(.knowraaBodyLg)
                .foregroundStyle(Color.textPrimary)
                .textSelection(.enabled)
                .lineSpacing(4)
                .multilineTextAlignment(.trailing)
                .padding(.horizontal, KnowraaSpacing.lg)
                .padding(.vertical, KnowraaSpacing.md)
                .background(Color.knowraaCard)
                .clipShape(userBubbleShape)
                .overlay(
                    userBubbleShape.stroke(Color.knowraaBorder, lineWidth: 1)
                )
                .frame(maxWidth: MessageBubbleMetrics.userMaxWidth, alignment: .trailing)
        }
    }

    private var assistantMessage: some View {
        HStack {
            VStack(alignment: .leading, spacing: KnowraaSpacing.md) {
                if message.streaming && !MessageContentSanitizer.hasVisibleContent(message.content) {
                    HStack(spacing: KnowraaSpacing.sm) {
                        StreamingCursorView()
                        Text("Thinking…")
                            .font(.knowraaBodyMd)
                            .foregroundStyle(Color.textMuted)
                    }
                } else {
                    AssistantMessageContentView(
                        content: message.content,
                        sources: message.sources,
                        streaming: message.streaming
                    ) { citationIndex in
                        chatStore.openSourcePanel(sources: message.sources, highlightIndex: citationIndex)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Spacer(minLength: 0)
        }
    }

    private var userBubbleShape: UnevenRoundedRectangle {
        UnevenRoundedRectangle(
            topLeadingRadius: KnowraaRadius.lg,
            bottomLeadingRadius: KnowraaRadius.lg,
            bottomTrailingRadius: KnowraaRadius.sm,
            topTrailingRadius: KnowraaRadius.lg,
            style: .continuous
        )
    }
}

private enum MessageBubbleMetrics {
    static let userLeadingSpacer: CGFloat = 80
    static let assistantTrailingSpacer: CGFloat = 40
    static let userMaxWidth: CGFloat = 520
    static let assistantMaxWidth: CGFloat = 720
}
