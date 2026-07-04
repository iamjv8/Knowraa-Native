import AppKit
import SwiftUI

struct SettingsView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: KnowraaSpacing.xl) {
                VStack(alignment: .leading, spacing: KnowraaSpacing.xs) {
                    Text("Settings")
                        .font(.knowraaPageTitle)
                        .foregroundStyle(Color.textPrimary)

                    Text("Manage your model, storage, and search index.")
                        .font(.knowraaBodyMd)
                        .foregroundStyle(Color.textSecondary)
                }

                modelSection
                storageSection
                dangerZoneSection
            }
            .padding(KnowraaSpacing.xxl)
            .contentMaxWidth(KnowraaLayout.settingsContentMaxWidth)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.knowraaSurface)
    }

    private var modelSection: some View {
        SettingsGroupCard(
            title: "Model",
            description: "The local AI that writes your answers."
        ) {
            ModelSectionView()
        }
    }

    private var storageSection: some View {
        SettingsGroupCard(
            title: "Storage",
            description: "Where Knowraa keeps your index and documents."
        ) {
            VStack(alignment: .leading, spacing: KnowraaSpacing.md) {
                SettingsPathRow(label: "Index", path: StoragePath.index.displayPath) {
                    openInFinder(StoragePath.index.expandedPath)
                }

                SettingsPathRow(label: "Documents", path: StoragePath.documents.displayPath) {
                    openInFinder(StoragePath.documents.expandedPath)
                }
            }
        }
    }

    private var dangerZoneSection: some View {
        SettingsGroupCard(
            title: "Danger Zone",
            description: "Irreversible actions that affect your search index."
        ) {
            ResetIndexButton()
        }
    }

    private func openInFinder(_ path: String) {
        NSWorkspace.shared.selectFile(nil, inFileViewerRootedAtPath: path)
    }
}

// MARK: - Group card

private struct SettingsGroupCard<Content: View>: View {
    let title: String
    let description: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: KnowraaSpacing.lg) {
            VStack(alignment: .leading, spacing: KnowraaSpacing.xs) {
                Text(title)
                    .font(.knowraaSectionTitle)
                    .foregroundStyle(Color.textPrimary)

                Text(description)
                    .font(.knowraaBodyMd)
                    .foregroundStyle(Color.textSecondary)
            }

            content
        }
        .knowraaSettingsGroup()
    }
}

// MARK: - Sections

struct ModelSectionView: View {
    @Environment(AppStore.self) private var appStore
    @Environment(ChatStore.self) private var chatStore
    @State private var showModelPicker = false
    @State private var isUpdatingModelState = false

    var body: some View {
        HStack(alignment: .center, spacing: KnowraaSpacing.lg) {
            VStack(alignment: .leading, spacing: KnowraaSpacing.sm) {
                Text(shortModelName)
                    .font(.knowraaCardTitle)
                    .foregroundStyle(Color.textPrimary)
                    .lineLimit(1)

                HStack(spacing: KnowraaSpacing.sm) {
                    Text(chipLabel)
                        .font(.knowraaCaption)
                        .foregroundStyle(Color.textMuted)

                    Text("·")
                        .foregroundStyle(Color.textMuted)

                    HStack(spacing: KnowraaSpacing.xs) {
                        Circle()
                            .fill(statusColor)
                            .frame(width: 6, height: 6)
                        Text(statusLabel)
                            .font(.knowraaCaption)
                            .foregroundStyle(Color.textMuted)
                    }
                }
            }

            Spacer(minLength: KnowraaSpacing.md)

            HStack(spacing: KnowraaSpacing.sm) {
                if appStore.llmLoaded {
                    KButton("Unload", variant: .ghost, isLoading: isUpdatingModelState) {
                        Task {
                            await unloadModel()
                        }
                    }
                    .disabled(chatStore.isStreaming || isUpdatingModelState)
                    .help(unloadHelpText)
                } else if !appStore.activeModel.isEmpty {
                    KButton("Load", variant: .secondary, isLoading: isUpdatingModelState) {
                        Task {
                            await loadModel()
                        }
                    }
                    .disabled(isUpdatingModelState)
                    .help("Load your model back into memory")
                }

                KButton("Change", variant: .secondary) {
                    showModelPicker = true
                }
            }
        }
        .sheet(isPresented: $showModelPicker) {
            ModelPickerSheet(currentModelId: appStore.activeModel)
        }
    }

    private var statusColor: Color {
        appStore.llmLoaded ? .statusSuccess : .statusWarning
    }

    private var statusLabel: String {
        if appStore.llmLoaded {
            return "Ready"
        }

        if appStore.activeModel.isEmpty {
            return "Not loaded"
        }

        return "Unloaded"
    }

    private var unloadHelpText: String {
        if chatStore.isStreaming {
            return "Wait for the current response to finish"
        }

        return "Free memory while keeping your model on disk"
    }

    @MainActor
    private func unloadModel() async {
        guard !chatStore.isStreaming else {
            return
        }

        isUpdatingModelState = true
        defer { isUpdatingModelState = false }

        do {
            try await appStore.unloadModel()
            ToastManager.shared.show("Model unloaded from memory", style: .success)
        } catch {
            ToastManager.shared.show("Couldn't unload the model", style: .error)
        }
    }

    @MainActor
    private func loadModel() async {
        isUpdatingModelState = true
        defer { isUpdatingModelState = false }

        do {
            try await appStore.loadActiveModel()
            ToastManager.shared.show("Model loaded", style: .success)
        } catch {
            ToastManager.shared.show("Couldn't load the model", style: .error)
        }
    }

    private var shortModelName: String {
        appStore.activeModel.split(separator: "/").last.map(String.init) ?? "No model selected"
    }

    private var chipLabel: String {
        appStore.chip == "apple_silicon" ? "Apple Silicon" : "Intel Mac"
    }
}

// MARK: - Components

private struct SettingsPathRow: View {
    let label: String
    let path: String
    let onOpen: () -> Void

    @State private var copied = false

    var body: some View {
        HStack(spacing: KnowraaSpacing.md) {
            Text(label)
                .font(.knowraaBodyMd)
                .foregroundStyle(Color.textSecondary)
                .frame(width: 88, alignment: .leading)

            Text(path)
                .font(.knowraaMonoSm)
                .foregroundStyle(Color.textMuted)
                .lineLimit(1)
                .truncationMode(.middle)
                .padding(.horizontal, KnowraaSpacing.md)
                .padding(.vertical, KnowraaSpacing.sm)
                .background(Color.knowraaElevated)
                .clipShape(RoundedRectangle(cornerRadius: KnowraaRadius.sm, style: .continuous))

            Spacer(minLength: 0)

            KIconButton(icon: copied ? "checkmark" : "doc.on.doc", size: .small, help: "Copy path") {
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(path, forType: .string)
                copied = true
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                    copied = false
                }
            }

            KButton("Open Folder", variant: .ghost, action: onOpen)
        }
    }
}

// MARK: - Model picker

struct ModelPickerSheet: View {
    let currentModelId: String

    @Environment(AppStore.self) private var appStore
    @Environment(ModelDownloadStore.self) private var modelDownloadStore
    @Environment(\.dismiss) private var dismiss
    @State private var models: [ModelInfo] = []
    @State private var isLoading = false
    @State private var downloadingModelId: String?
    @State private var loadingModelId: String?
    @State private var errorMessage = ""

    var body: some View {
        VStack(alignment: .leading, spacing: KnowraaSpacing.lg) {
            HStack {
                Text("Choose model")
                    .font(.knowraaPageTitle)
                    .foregroundStyle(Color.textPrimary)

                Spacer()

                Button("Done") {
                    dismiss()
                }
                .font(.knowraaBodyMd)
                .foregroundStyle(Color.knowraaTeal)
                .buttonStyle(.plain)
            }

            if isLoading {
                VStack(spacing: KnowraaSpacing.md) {
                    ForEach(0..<3, id: \.self) { _ in
                        SkeletonCard()
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                if downloadingModelId != nil {
                    Text("Track download progress in the top-right panel.")
                        .font(.knowraaCaption)
                        .foregroundStyle(Color.textSecondary)
                }

                if !errorMessage.isEmpty {
                    Text(errorMessage)
                        .font(.knowraaCaption)
                        .foregroundStyle(Color.statusError)
                }

                ScrollView {
                    VStack(spacing: KnowraaSpacing.sm) {
                        ForEach(compatibleModels) { model in
                            ModelOptionRow(
                                model: model,
                                isCurrent: isCurrent(model),
                                isBusy: busyModelId == model.id,
                                isDisabled: busyModelId != nil && busyModelId != model.id,
                                onDownload: {
                                    Task {
                                        await download(model)
                                    }
                                },
                                onUse: {
                                    Task {
                                        await use(model)
                                    }
                                }
                            )
                        }
                    }
                }
            }
        }
        .padding(KnowraaSpacing.xxl)
        .frame(width: 560, height: 480)
        .background(Color.knowraaBase)
        .task {
            await loadModels()
        }
    }

    private func loadModels() async {
        isLoading = true
        defer { isLoading = false }
        models = (try? await APIClient.shared.listModels()) ?? []
    }

    private var compatibleModels: [ModelInfo] {
        let chipModels = models.filter { $0.chip == appStore.chip }
        return chipModels.isEmpty ? models : chipModels
    }

    private var busyModelId: String? {
        downloadingModelId ?? loadingModelId
    }

    @MainActor
    private func download(_ model: ModelInfo) async {
        guard downloadingModelId == nil, loadingModelId == nil else {
            return
        }

        downloadingModelId = model.id
        errorMessage = ""

        do {
            try await modelDownloadStore.trackLLMDownload(
                modelId: model.id,
                modelName: model.name,
                totalGB: model.sizeGb
            ) {
                ToastManager.shared.show("\(model.name) downloaded", style: .success)
                await loadModels()
            }
        } catch {
            errorMessage = "Unable to download \(model.name)."
        }

        downloadingModelId = nil
    }

    @MainActor
    private func use(_ model: ModelInfo) async {
        guard downloadingModelId == nil, loadingModelId == nil else {
            return
        }

        loadingModelId = model.id
        errorMessage = ""
        defer { loadingModelId = nil }

        do {
            try await APIClient.shared.loadModel(model.id)
            await refreshAppStore()
            models = try await APIClient.shared.listModels()
            ToastManager.shared.show("Using \(model.name)", style: .success)
        } catch {
            errorMessage = "Unable to use \(model.name)."
        }
    }

    @MainActor
    private func refreshAppStore() async {
        guard let health = try? await APIClient.shared.health() else {
            appStore.llmLoaded = true
            appStore.activeModel = loadingModelId ?? appStore.activeModel
            appStore.onboardingRequired = false
            return
        }

        appStore.llmLoaded = health.llmLoaded
        appStore.activeModel = health.model
        appStore.onboardingRequired = health.onboardingRequired
        appStore.showOnboarding = health.onboardingRequired
        appStore.chip = health.chip
    }

    private func isCurrent(_ model: ModelInfo) -> Bool {
        let activeModelId = appStore.activeModel.isEmpty ? currentModelId : appStore.activeModel
        return model.active
            || model.id == activeModelId
            || activeModelId.hasSuffix(model.id.split(separator: "/").last.map(String.init) ?? model.id)
    }
}

private struct ModelOptionRow: View {
    let model: ModelInfo
    let isCurrent: Bool
    let isBusy: Bool
    let isDisabled: Bool
    let onDownload: () -> Void
    let onUse: () -> Void

    var body: some View {
        HStack(spacing: KnowraaSpacing.md) {
            VStack(alignment: .leading, spacing: KnowraaSpacing.xs) {
                HStack(spacing: KnowraaSpacing.sm) {
                    Text(model.name)
                        .font(.knowraaBodyMd.weight(.medium))
                        .foregroundStyle(Color.textPrimary)

                    if let label = model.label {
                        Text(label)
                            .font(.knowraaLabel)
                            .foregroundStyle(Color.textInverse)
                            .padding(.horizontal, KnowraaSpacing.sm)
                            .padding(.vertical, KnowraaSpacing.xs)
                            .background(Color.knowraaTeal)
                            .clipShape(Capsule())
                    }
                }

                HStack(spacing: KnowraaSpacing.sm) {
                    Text("\(model.sizeGb, specifier: "%.1f") GB")
                    Text(model.downloaded ? "On disk" : "Not downloaded")
                }
                .font(.knowraaMonoSm)
                .foregroundStyle(Color.textMuted)
            }

            Spacer()

            actionView
        }
        .padding(KnowraaSpacing.lg)
        .background(isCurrent ? Color.knowraaTealDim.opacity(0.4) : Color.knowraaElevated)
        .clipShape(RoundedRectangle(cornerRadius: KnowraaRadius.md, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: KnowraaRadius.md, style: .continuous)
                .stroke(isCurrent ? Color.knowraaTeal.opacity(0.5) : Color.knowraaBorder, lineWidth: 1)
        )
        .opacity(isDisabled ? 0.5 : 1)
    }

    @ViewBuilder
    private var actionView: some View {
        if isBusy {
            KSpinner(size: .small)
        } else if isCurrent {
            Text("In use")
                .font(.knowraaCaption)
                .foregroundStyle(Color.statusSuccess)
        } else if model.downloaded {
            KButton("Use", variant: .primary, action: onUse)
                .disabled(isDisabled)
        } else {
            KButton("Download", variant: .secondary, action: onDownload)
                .disabled(isDisabled)
        }
    }
}

private struct ResetIndexButton: View {
    @State private var showResetConfirm = false

    var body: some View {
        KButton("Reset index", variant: .danger) {
            showResetConfirm = true
        }
        .confirmationDialog(
            "Reset the search index?",
            isPresented: $showResetConfirm,
            titleVisibility: .visible
        ) {
            Button("Reset index", role: .destructive) {
                Task {
                    try? await APIClient.shared.resetIndex()
                }
            }
        } message: {
            Text("Clears the search index. Your files stay on disk — re-index to search again.")
        }
    }
}

// MARK: - Constants

private enum StoragePath {
    case index
    case documents

    var displayPath: String {
        switch self {
        case .index:
            return "~/.knowraa/chroma_db"
        case .documents:
            return "~/.knowraa/documents"
        }
    }

    var expandedPath: String {
        (displayPath as NSString).expandingTildeInPath
    }
}
