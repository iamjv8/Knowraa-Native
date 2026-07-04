import SwiftUI

struct OnboardingView: View {
    @Environment(AppStore.self) private var appStore
    @Environment(ModelDownloadStore.self) private var modelDownloadStore

    @State private var selectedModelId = ""
    @State private var models: [ModelInfo] = []
    @State private var isLoadingModels = false
    @State private var isDownloading = false
    @State private var errorMessage = ""
    @State private var isSkipHovered = false

    var body: some View {
        VStack(spacing: KnowraaSpacing.xxl) {
            KnowraaLogoView(isGenerating: isDownloading)
                .frame(width: OnboardingMetrics.logoSize, height: OnboardingMetrics.logoSize)

            VStack(spacing: KnowraaSpacing.sm) {
                Text("Welcome to Knowraa")
                    .font(.knowraaDisplayLg)
                    .foregroundStyle(Color.textPrimary)

                Text("Choose a model to get started.\nAll models run locally. Nothing leaves your Mac.")
                    .font(.knowraaBodyMd)
                    .foregroundStyle(Color.textSecondary)
                    .multilineTextAlignment(.center)
            }

            if isDownloading {
                VStack(spacing: KnowraaSpacing.md) {
                    KSpinner()

                    Text(isLoadingExistingModel ? "Loading model" : "Downloading in progress")
                        .font(.knowraaBodyMd.weight(.medium))
                        .foregroundStyle(Color.textPrimary)

                    Text(
                        isLoadingExistingModel
                            ? "Preparing the model for local inference."
                            : "Track progress in the download panel at the top right."
                    )
                        .font(.knowraaBodySm)
                        .foregroundStyle(Color.textSecondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, KnowraaSpacing.xl)
            } else {
                modelSelection
            }

            if !errorMessage.isEmpty {
                Text(errorMessage)
                    .font(.knowraaBodySm)
                    .foregroundStyle(Color.statusError)
                    .multilineTextAlignment(.center)
            }
        }
        .padding(KnowraaSpacing.xxxl)
        .frame(width: OnboardingMetrics.sheetWidth)
        .background(Color.knowraaCard)
        .clipShape(RoundedRectangle(cornerRadius: KnowraaRadius.xl, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: KnowraaRadius.xl, style: .continuous)
                .stroke(Color.knowraaBorder)
        )
        .task {
            await loadModels()
        }
    }

    private var modelSelection: some View {
        VStack(spacing: KnowraaSpacing.lg) {
            if isLoadingModels {
                KSpinner()
                    .frame(height: OnboardingMetrics.loadingHeight)
            } else {
                VStack(spacing: KnowraaSpacing.sm) {
                    ForEach(filteredModels) { model in
                        ModelOptionView(
                            model: model,
                            isSelected: selectedModelId == model.id
                        ) {
                            selectedModelId = model.id
                            errorMessage = ""
                        }
                    }
                }
            }

            KButton(primaryActionTitle, variant: .primary) {
                Task {
                    await startModelAction()
                }
            }
            .frame(maxWidth: OnboardingMetrics.buttonMaxWidth)
            .disabled(selectedModelId.isEmpty || isLoadingModels)

            Button("Skip for now. Set a model in Settings") {
                appStore.showOnboarding = false
            }
            .font(.knowraaBodySm)
            .foregroundStyle(isSkipHovered ? Color.textSecondary : Color.textMuted)
            .buttonStyle(.plain)
            .onHover { isSkipHovered = $0 }
            .animation(.knowraaFade, value: isSkipHovered)
        }
    }

    private var filteredModels: [ModelInfo] {
        let chipModels = models.filter { $0.chip == appStore.chip }
        return chipModels.isEmpty ? models : chipModels
    }

    @MainActor
    private func loadModels() async {
        guard models.isEmpty else {
            return
        }

        isLoadingModels = true
        defer { isLoadingModels = false }

        do {
            models = try await APIClient.shared.listModels()
            selectedModelId = filteredModels.first(where: { $0.active })?.id
                ?? filteredModels.first(where: { $0.downloaded })?.id
                ?? filteredModels.first(where: { $0.label == "Recommended" })?.id
                ?? filteredModels.first?.id
                ?? ""
        } catch {
            errorMessage = "Unable to load available models."
        }
    }

    @MainActor
    private func startModelAction() async {
        guard !selectedModelId.isEmpty else {
            return
        }

        isDownloading = true
        errorMessage = ""

        do {
            if selectedModel?.downloaded == true {
                try await modelDownloadStore.trackLLMLoad(
                    modelId: selectedModelId,
                    modelName: shortName(selectedModelId)
                ) {
                    await finishOnboarding()
                }
            } else {
                try await modelDownloadStore.trackLLMDownload(
                    modelId: selectedModelId,
                    modelName: shortName(selectedModelId),
                    totalGB: selectedModel?.sizeGb ?? 0
                ) {
                    await finishOnboarding()
                }
            }
        } catch {
            errorMessage = selectedModel?.downloaded == true
                ? "Unable to load this model."
                : "Unable to download or load this model."
        }

        isDownloading = false
    }

    @MainActor
    private func finishOnboarding() async {
        guard let health = try? await APIClient.shared.health() else {
            appStore.llmLoaded = true
            appStore.activeModel = selectedModelId
            appStore.onboardingRequired = false
            appStore.showOnboarding = false
            return
        }

        appStore.llmLoaded = health.llmLoaded
        appStore.activeModel = health.model
        appStore.onboardingRequired = health.onboardingRequired
        appStore.showOnboarding = health.onboardingRequired
        appStore.chip = health.chip
    }

    private var isLoadingExistingModel: Bool {
        selectedModel?.downloaded == true
    }

    private var primaryActionTitle: String {
        if selectedModel?.downloaded == true {
            return "Use \(shortName(selectedModelId))"
        }

        return "Download \(shortName(selectedModelId))"
    }

    private var selectedModel: ModelInfo? {
        models.first { $0.id == selectedModelId }
    }

    private func shortName(_ id: String) -> String {
        id.split(separator: "/").last.map(String.init) ?? id
    }
}

private enum OnboardingMetrics {
    static let sheetWidth: CGFloat = 480
    static let logoSize: CGFloat = 48
    static let buttonMaxWidth: CGFloat = 280
    static let loadingHeight: CGFloat = 120
    static let percentScale = 100.0
}
