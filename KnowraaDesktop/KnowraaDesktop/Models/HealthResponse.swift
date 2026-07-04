import Foundation

struct RagModelHealth: Codable {
    let modelId: String
    let downloaded: Bool
    let loaded: Bool
    let status: String
    let progress: Double
    let message: String
    let sizeGb: Double

    enum CodingKeys: String, CodingKey {
        case modelId = "model_id"
        case downloaded
        case loaded
        case status
        case progress
        case message
        case sizeGb = "size_gb"
    }
}

struct HealthResponse: Codable {
    let status: String
    let llmLoaded: Bool
    let model: String
    let chip: String
    let onboardingRequired: Bool
    let embeddingModel: RagModelHealth
    let rerankerModel: RagModelHealth

    enum CodingKeys: String, CodingKey {
        case status = "status"
        case llmLoaded = "llm_loaded"
        case model = "model"
        case chip = "chip"
        case onboardingRequired = "onboarding_required"
        case embeddingModel = "embedding_model"
        case rerankerModel = "reranker_model"
    }
}
