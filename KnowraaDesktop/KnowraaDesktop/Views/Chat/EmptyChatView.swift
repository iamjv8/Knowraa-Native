import SwiftUI

struct EmptyChatView: View {
    @Environment(ChatStore.self) private var chatStore
    @Environment(DocumentStore.self) private var documentStore

    var body: some View {
        VStack(spacing: KnowraaSpacing.xxl) {
            KnowraaLogoView(isGenerating: false)
                .frame(width: 56, height: 56)

            VStack(spacing: KnowraaSpacing.sm) {
                Text("Ask anything about your documents")
                    .font(.knowraaSectionTitle)
                    .foregroundStyle(Color.textPrimary)
                    .multilineTextAlignment(.center)

                Text("Knowraa reads your uploaded documents and answers questions.\nYour data never leaves this Mac.")
                    .font(.knowraaBodyMd)
                    .foregroundStyle(Color.textSecondary)
                    .multilineTextAlignment(.center)
                    .lineSpacing(4)
                    .frame(maxWidth: 380)
            }

            if hasIndexedDocuments {
                HStack(spacing: KnowraaSpacing.md) {
                    SuggestionChip(text: "Summarise the main points") {
                        sendSuggestion("Summarise the main points")
                    }

                    SuggestionChip(text: "What are the key findings?") {
                        sendSuggestion("What are the key findings?")
                    }

                    SuggestionChip(text: "List any action items") {
                        sendSuggestion("List any action items")
                    }
                }
            } else {
                VStack(spacing: KnowraaSpacing.md) {
                    Text("Upload a document to start asking questions")
                        .font(.knowraaBodyMd)
                        .foregroundStyle(Color.textSecondary)

                    KButton("Add Documents", variant: .primary) {
                        NotificationCenter.default.post(name: .knowraaAddDocuments, object: nil)
                    }
                }
            }
        }
        .padding(KnowraaSpacing.xxxl)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentMaxWidth(KnowraaLayout.chatContentMaxWidth)
        .task {
            if documentStore.documents.isEmpty {
                await documentStore.loadDocuments()
            }
        }
    }

    private var hasIndexedDocuments: Bool {
        documentStore.documents.contains { $0.status == .indexed }
    }

    private func sendSuggestion(_ text: String) {
        Task {
            await chatStore.sendMessage(text)
        }
    }
}

struct SuggestionChip: View {
    let text: String
    let onTap: () -> Void

    @State private var isHovered = false

    var body: some View {
        Button(action: onTap) {
            Text(text)
                .font(.knowraaBodyMd)
                .foregroundStyle(isHovered ? Color.knowraaTeal : Color.textSecondary)
                .padding(.horizontal, KnowraaSpacing.lg)
                .padding(.vertical, KnowraaSpacing.sm)
                .background(isHovered ? Color.knowraaTealDim.opacity(0.5) : Color.knowraaCard)
                .clipShape(RoundedRectangle(cornerRadius: KnowraaRadius.md, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: KnowraaRadius.md, style: .continuous)
                        .stroke(isHovered ? Color.knowraaTeal.opacity(0.4) : Color.knowraaBorder, lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .animation(.knowraaFade, value: isHovered)
    }
}
