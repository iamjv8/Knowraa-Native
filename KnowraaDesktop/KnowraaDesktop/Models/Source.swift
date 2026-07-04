import Foundation

struct Source: Identifiable, Codable {
    var id: String { chunkId }

    let chunkId: String
    let filename: String
    let pageNumber: Int
    let text: String
    let score: Double

    enum CodingKeys: String, CodingKey {
        case chunkId = "chunk_id"
        case filename = "filename"
        case pageNumber = "page_number"
        case text = "text"
        case score = "score"
    }
}
