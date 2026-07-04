import Foundation

struct UploadResponse: Codable {
    let docId: String
    let filename: String
    let status: String

    enum CodingKeys: String, CodingKey {
        case docId = "doc_id"
        case filename = "filename"
        case status = "status"
    }
}
