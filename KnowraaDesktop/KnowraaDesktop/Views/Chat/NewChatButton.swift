import SwiftUI

struct NewChatButton: View {
    @Environment(ChatStore.self) private var chatStore

    @State private var isHovered = false

    private var isDisabled: Bool {
        chatStore.isStreaming
    }

    var body: some View {
        Button(action: startNewChat) {
            HStack(spacing: KnowraaSpacing.xs) {
                Image(systemName: "square.and.pencil")
                    .font(.system(size: 13, weight: .medium))

                Text("New Chat")
                    .font(.knowraaBodyMd.weight(.medium))
            }
            .foregroundStyle(isHovered ? Color.textPrimary : Color.textSecondary)
            .padding(.horizontal, KnowraaSpacing.md)
            .padding(.vertical, KnowraaSpacing.sm)
            .background(isHovered ? Color.knowraaElevated : Color.knowraaCard)
            .clipShape(RoundedRectangle(cornerRadius: KnowraaRadius.md, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: KnowraaRadius.md, style: .continuous)
                    .stroke(Color.knowraaBorder, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .disabled(isDisabled)
        .opacity(isDisabled ? 0.45 : 1)
        .help(isDisabled ? "Wait for the current response to finish" : "New Chat (⌘N)")
        .onHover { isHovered = $0 }
        .animation(.knowraaFade, value: isHovered)
    }

    private func startNewChat() {
        NotificationCenter.default.post(name: .knowraaNewConversation, object: nil)
    }
}
