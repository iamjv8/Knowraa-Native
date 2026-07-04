import Foundation

struct KnowraaDocument: Identifiable, Codable {
    let id: String
    let filename: String
    var status: DocumentStatusEnum
    var chunkCount: Int
    let fileSize: Int
    let createdAt: Date

    enum CodingKeys: String, CodingKey {
        case id = "id"
        case filename = "filename"
        case status = "status"
        case chunkCount = "chunk_count"
        case fileSize = "file_size"
        case createdAt = "created_at"
    }
}

enum DocumentStatusEnum: String, Codable {
    case pending
    case indexing
    case indexed
    case error
}
