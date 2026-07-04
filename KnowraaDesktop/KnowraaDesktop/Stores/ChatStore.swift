import Foundation
import Observation
import SwiftUI

@Observable
final class ChatStore {
    var messages: [Message] = []
    var activeConversationId: String?
    var isStreaming = false
    var sourcePanelOpen = false
    var activeSources: [Source] = []
    var selectedDocIds: [String] = []

    @ObservationIgnored private let sseClient = SSEClient()

    @MainActor
    func sendMessage(_ query: String) async {
        let trimmedQuery = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedQuery.isEmpty else {
            return
        }

        let userMessage = Message(
            id: UUID().uuidString,
            role: .user,
            content: trimmedQuery,
            sources: [],
            timestamp: Date(),
            streaming: false
        )
        messages.append(userMessage)

        let assistantId = UUID().uuidString
        let assistantMessage = Message(
            id: assistantId,
            role: .assistant,
            content: "",
            sources: [],
            timestamp: Date(),
            streaming: true
        )
        messages.append(assistantMessage)
        isStreaming = true

        let request = ChatRequest(
            query: trimmedQuery,
            docIds: selectedDocIds,
            conversationId: activeConversationId
        )

        for await event in sseClient.stream(request: request) {
            switch event {
            case .token(let token):
                updateAssistantMessage(id: assistantId) { message in
                    message.content += token
                }
            case .sources(let sources):
                updateAssistantMessage(id: assistantId) { message in
                    message.sources = sources
                }
            case .done(let conversationId, _):
                updateAssistantMessage(id: assistantId) { message in
                    message.streaming = false
                }
                activeConversationId = conversationId
                isStreaming = false
            case .error(let message):
                updateAssistantMessage(id: assistantId) { assistantMessage in
                    assistantMessage.content = "⚠ \(message)"
                    assistantMessage.streaming = false
                }
                isStreaming = false
            }
        }

        if isStreaming {
            updateAssistantMessage(id: assistantId) { message in
                message.streaming = false
            }
            isStreaming = false
        }
    }

    @MainActor
    func openSourcePanel(sources: [Source], highlightIndex: Int? = nil) {
        activeSources = sources

        withAnimation(.knowraaSlide) {
            sourcePanelOpen = true
        }
    }

    @MainActor
    func closeSourcePanel() {
        withAnimation(.knowraaSlide) {
            sourcePanelOpen = false
        }
    }

    @MainActor
    func clearConversation() {
        messages = []
        activeConversationId = nil
        sourcePanelOpen = false
        activeSources = []
    }

    @MainActor
    func startNewConversation() {
        guard !isStreaming else {
            return
        }

        clearConversation()
    }

    @MainActor
    private func updateAssistantMessage(id: String, update: (inout Message) -> Void) {
        guard let index = messages.firstIndex(where: { $0.id == id }) else {
            return
        }

        update(&messages[index])
    }
}
