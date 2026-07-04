import Foundation

struct DocumentStatus: Codable {
    let status: DocumentStatusEnum
    let progress: Int?
    let chunkCount: Int?

    enum CodingKeys: String, CodingKey {
        case status = "status"
        case progress = "progress"
        case chunkCount = "chunk_count"
    }
}
