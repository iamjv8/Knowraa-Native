import Foundation

enum SSEEvent {
    case token(String)
    case sources([Source])
    case done(conversationId: String, totalTokens: Int)
    case error(String)
}
