import Foundation
import Observation

@Observable
final class AppStore {
    var sidecarStatus: SidecarManager.Status = .starting
    var llmLoaded = false
    var activeModel = ""
    var onboardingRequired = false
    var showOnboarding = false
    var chip = ""
    var ragModelsReady = false

    @MainActor
    func startup(modelDownloadStore: ModelDownloadStore) async {
        await SidecarManager.shared.start()
        sidecarStatus = SidecarManager.shared.status

        guard case .ready = sidecarStatus else {
            return
        }

        await waitForRAGModels(modelDownloadStore: modelDownloadStore)
        await NotificationManager.shared.requestPermission()
        await refreshHealth()
    }

    @MainActor
    func refreshHealth() async {
        guard let health = try? await APIClient.shared.health() else {
            return
        }

        applyHealth(health)
    }

    @MainActor
    func loadActiveModel() async throws {
        guard !activeModel.isEmpty else {
            return
        }

        try await APIClient.shared.loadModel(activeModel)
        await refreshHealth()
    }

    @MainActor
    func unloadModel() async throws {
        try await APIClient.shared.unloadModel()
        await refreshHealth()
    }

    @MainActor
    private func waitForRAGModels(modelDownloadStore: ModelDownloadStore) async {
        let pollIntervalNanoseconds: UInt64 = 500_000_000
        let maxAttempts = 600

        for _ in 0..<maxAttempts {
            guard let health = try? await APIClient.shared.health() else {
                try? await Task.sleep(nanoseconds: pollIntervalNanoseconds)
                continue
            }

            modelDownloadStore.updateFromRAGHealth(health)
            ragModelsReady = health.embeddingModel.loaded && health.rerankerModel.loaded

            if ragModelsReady {
                modelDownloadStore.complete()
                applyHealth(health)
                return
            }

            try? await Task.sleep(nanoseconds: pollIntervalNanoseconds)
        }

        modelDownloadStore.fail("Timed out while preparing local search models.")
    }

    @MainActor
    private func applyHealth(_ health: HealthResponse) {
        llmLoaded = health.llmLoaded
        activeModel = health.model
        onboardingRequired = health.onboardingRequired
        showOnboarding = onboardingRequired
        chip = health.chip
        ragModelsReady = health.embeddingModel.loaded && health.rerankerModel.loaded
    }
}
