import Foundation

struct ModelInfo: Identifiable, Codable {
    let id: String
    let name: String
    let label: String?
    let sizeGb: Double
    let minRamGb: Int
    let chip: String
    let description: String
    let downloaded: Bool
    let active: Bool

    enum CodingKeys: String, CodingKey {
        case id = "id"
        case name = "name"
        case label = "label"
        case sizeGb = "size_gb"
        case minRamGb = "min_ram_gb"
        case chip = "chip"
        case description = "description"
        case downloaded = "downloaded"
        case active = "active"
    }
}
