import Foundation

struct ChatRequest: Codable {
    let query: String
    let docIds: [String]
    let conversationId: String?

    enum CodingKeys: String, CodingKey {
        case query = "query"
        case docIds = "doc_ids"
        case conversationId = "conversation_id"
    }
}
