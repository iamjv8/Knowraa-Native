import Foundation

struct Message: Identifiable, Codable {
    let id: String
    let role: MessageRole
    var content: String
    var sources: [Source]
    let timestamp: Date
    var streaming: Bool

    enum CodingKeys: String, CodingKey {
        case id = "id"
        case role = "role"
        case content = "content"
        case sources = "sources"
        case timestamp = "timestamp"
        case streaming = "streaming"
    }
}

enum MessageRole: String, Codable {
    case user
    case assistant
}
