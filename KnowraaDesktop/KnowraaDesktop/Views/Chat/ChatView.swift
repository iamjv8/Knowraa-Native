import SwiftUI

struct ChatView: View {
    @Environment(ChatStore.self) private var chatStore
    @State private var inputText = ""

    var body: some View {
        VStack(spacing: 0) {
            chatHeader

            if chatStore.messages.isEmpty {
                EmptyChatView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                messageThread
            }

            composerSection
        }
        .background(Color.knowraaSurface)
        .onReceive(NotificationCenter.default.publisher(for: .knowraaNewConversation)) { _ in
            inputText = ""
        }
    }

    private var chatHeader: some View {
        chatColumn {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: KnowraaSpacing.xs) {
                    Text("Ask Knowraa")
                        .font(.knowraaPageTitle)
                        .foregroundStyle(Color.textPrimary)

                    Text("Search your local documents privately.")
                        .font(.knowraaBodyMd)
                        .foregroundStyle(Color.textSecondary)
                }

                Spacer()

                HStack(spacing: KnowraaSpacing.sm) {
                    NewChatButton()
                    DocFilterView()
                }
            }
        }
        .padding(.horizontal, KnowraaSpacing.xxl)
        .padding(.top, KnowraaSpacing.xxl)
        .padding(.bottom, KnowraaSpacing.lg)
    }

    private var messageThread: some View {
        ScrollViewReader { proxy in
            ScrollView {
                chatColumn {
                    LazyVStack(spacing: KnowraaSpacing.xxl) {
                        ForEach(chatStore.messages) { message in
                            MessageBubbleView(message: message)
                                .id(message.id)
                        }
                    }
                    .padding(.vertical, KnowraaSpacing.lg)
                }
                .padding(.horizontal, KnowraaSpacing.xxl)
            }
            .onChange(of: chatStore.messages.count) { _, _ in
                scrollToLastMessage(proxy)
            }
            .onChange(of: chatStore.messages.last?.content) { _, _ in
                scrollToLastMessage(proxy)
            }
        }
    }

    private var composerSection: some View {
        VStack(spacing: KnowraaSpacing.sm) {
            chatColumn {
                ChatInputView(text: $inputText) {
                    sendMessage()
                }
            }
            .padding(.horizontal, KnowraaSpacing.xxl)
            .padding(.top, KnowraaSpacing.sm)

            Text("Knowraa runs privately on your device.")
                .font(.knowraaCaption)
                .foregroundStyle(Color.textMuted)
                .padding(.bottom, KnowraaSpacing.lg)
        }
    }

    private func chatColumn<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        HStack(spacing: 0) {
            Spacer(minLength: 0)
            content()
                .frame(maxWidth: KnowraaLayout.chatContentMaxWidth)
            Spacer(minLength: 0)
        }
    }

    private func sendMessage() {
        let query = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty, !chatStore.isStreaming else {
            return
        }

        inputText = ""
        Task {
            await chatStore.sendMessage(query)
        }
    }

    private func scrollToLastMessage(_ proxy: ScrollViewProxy) {
        guard let lastMessageId = chatStore.messages.last?.id else {
            return
        }

        withAnimation(.knowraaSlide) {
            proxy.scrollTo(lastMessageId, anchor: .bottom)
        }
    }
}
