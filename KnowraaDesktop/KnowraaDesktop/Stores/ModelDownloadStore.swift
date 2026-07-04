import Foundation
import Observation

@Observable
final class ModelDownloadStore {
    struct ActiveDownload: Identifiable {
        let id: String
        let title: String
        var subtitle: String
        var progress: Double
        var downloadedGB: Double
        var totalGB: Double
        var showsByteProgress: Bool
    }

    private(set) var activeDownload: ActiveDownload?

    var isActive: Bool {
        activeDownload != nil
    }

    @MainActor
    func updateFromRAGHealth(_ health: HealthResponse) {
        if health.embeddingModel.loaded && health.rerankerModel.loaded {
            activeDownload = nil
            return
        }

        if !health.embeddingModel.loaded {
            activeDownload = ragDownload(
                id: "embedding",
                model: health.embeddingModel,
                overallStart: 0.0,
                overallWeight: 0.5
            )
            return
        }

        activeDownload = ragDownload(
            id: "reranker",
            model: health.rerankerModel,
            overallStart: 0.5,
            overallWeight: 0.5
        )
    }

    @MainActor
    func beginLLMDownload(modelId: String, modelName: String, totalGB: Double) {
        activeDownload = ActiveDownload(
            id: modelId,
            title: "Downloading \(modelName)",
            subtitle: "Keep Knowraa open while the model downloads.",
            progress: 0,
            downloadedGB: 0,
            totalGB: totalGB,
            showsByteProgress: true
        )
    }

    @MainActor
    func updateLLMProgress(modelId: String, progressPercent: Double, downloadedGB: Double, totalGB: Double) {
        guard var download = activeDownload, download.id == modelId else {
            return
        }

        download.progress = min(max(progressPercent / ModelDownloadMetrics.percentScale, 0), 1)
        download.downloadedGB = downloadedGB
        download.totalGB = totalGB
        activeDownload = download
    }

    @MainActor
    func beginLLMLoad(modelId: String, modelName: String) {
        activeDownload = ActiveDownload(
            id: modelId,
            title: "Loading \(modelName)",
            subtitle: "Preparing the model for local inference.",
            progress: 0.95,
            downloadedGB: 0,
            totalGB: 0,
            showsByteProgress: false
        )
    }

    @MainActor
    func complete() {
        activeDownload = nil
    }

    @MainActor
    func fail(_ message: String) {
        guard var download = activeDownload else {
            return
        }

        download.subtitle = message
        activeDownload = download
    }

    @MainActor
    func trackLLMLoad(
        modelId: String,
        modelName: String,
        onDone: @escaping () async -> Void
    ) async throws {
        beginLLMLoad(modelId: modelId, modelName: modelName)
        try await APIClient.shared.loadModel(modelId)
        complete()
        await onDone()
    }

    @MainActor
    func trackLLMDownload(
        modelId: String,
        modelName: String,
        totalGB: Double,
        onDone: @escaping () async -> Void
    ) async throws {
        beginLLMDownload(modelId: modelId, modelName: modelName, totalGB: totalGB)

        try await APIClient.shared.downloadModel(modelId)

        for await event in APIClient.shared.modelDownloadEvents() {
            switch event {
            case .progress(let eventModelId, let progress, let downloaded, let total):
                guard eventModelId.isEmpty || eventModelId == modelId else {
                    continue
                }

                updateLLMProgress(
                    modelId: modelId,
                    progressPercent: progress,
                    downloadedGB: downloaded,
                    totalGB: total
                )
            case .done(let eventModelId):
                guard eventModelId == modelId else {
                    continue
                }

                beginLLMLoad(modelId: modelId, modelName: modelName)
                try await APIClient.shared.loadModel(modelId)
                complete()
                await onDone()
                return
            case .error(let message):
                fail(message)
                throw ModelDownloadStoreError.downloadFailed(message)
            }
        }

        throw ModelDownloadStoreError.downloadEndedUnexpectedly
    }

    @MainActor
    private func ragDownload(
        id: String,
        model: RagModelHealth,
        overallStart: Double,
        overallWeight: Double
    ) -> ActiveDownload {
        let shortName = model.modelId.split(separator: "/").last.map(String.init) ?? model.modelId
        let modelProgress = min(max(model.progress, 0), 1)
        let overallProgress = overallStart + (modelProgress * overallWeight)
        let estimatedDownloaded = model.sizeGb * modelProgress

        return ActiveDownload(
            id: id,
            title: phaseTitle(for: model.status, shortName: shortName),
            subtitle: model.message.isEmpty ? "Preparing local search models." : model.message,
            progress: min(max(overallProgress, 0.02), 0.99),
            downloadedGB: estimatedDownloaded,
            totalGB: model.sizeGb,
            showsByteProgress: model.status == "downloading"
        )
    }

    private func phaseTitle(for status: String, shortName: String) -> String {
        if status == "loading" {
            return "Loading \(shortName)"
        }

        if status.hasPrefix("download_failed") || status.hasPrefix("load_failed") {
            return "Model setup failed"
        }

        return "Downloading \(shortName)"
    }
}

enum ModelDownloadStoreError: LocalizedError {
    case downloadFailed(String)
    case downloadEndedUnexpectedly

    var errorDescription: String? {
        switch self {
        case .downloadFailed(let message):
            return message
        case .downloadEndedUnexpectedly:
            return "The model download ended before completion."
        }
    }
}

private enum ModelDownloadMetrics {
    static let percentScale = 100.0
}
