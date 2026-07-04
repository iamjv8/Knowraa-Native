import SwiftUI

struct IngestionProgressView: View {
    let docId: String
    let filename: String

    @State private var progress: Int = IngestionProgressMetrics.initialProgress
    @State private var isPolling = true
    @State private var notifiedStatus: DocumentStatusEnum?

    var body: some View {
        HStack(spacing: KnowraaSpacing.sm) {
            KProgressBar(value: Double(progress) / IngestionProgressMetrics.percentTotal)

            Text("\(progress)%")
                .font(.knowraaBodySm)
                .foregroundStyle(Color.textMuted)
                .fixedSize()
        }
        .task {
            await pollStatus()
        }
    }

    private func pollStatus() async {
        while isPolling {
            guard let status = try? await APIClient.shared.documentStatus(docId) else {
                try? await Task.sleep(nanoseconds: IngestionProgressMetrics.pollIntervalNanoseconds)
                continue
            }

            progress = status.progress ?? progress

            if status.status == .indexed || status.status == .error {
                progress = status.status == .indexed ? IngestionProgressMetrics.completeProgress : progress
                notifyIfNeeded(for: status.status)
                isPolling = false
                break
            }

            try? await Task.sleep(nanoseconds: IngestionProgressMetrics.pollIntervalNanoseconds)
        }
    }

    @MainActor
    private func notifyIfNeeded(for status: DocumentStatusEnum) {
        guard notifiedStatus != status else {
            return
        }

        notifiedStatus = status

        switch status {
        case .indexed:
            ToastManager.shared.show("\(filename) is ready", style: .success)
            NotificationManager.shared.notifyIndexed(filename: filename)
        case .error:
            ToastManager.shared.show("Failed to index \(filename)", style: .error)
        case .pending, .indexing:
            break
        }
    }
}

private enum IngestionProgressMetrics {
    static let initialProgress = 0
    static let completeProgress = 100
    static let percentTotal = 100.0
    static let pollIntervalNanoseconds: UInt64 = 1_500_000_000
}
