import SwiftUI

struct KModelDownloadPopup: View {
    @Environment(ModelDownloadStore.self) private var modelDownloadStore

    var body: some View {
        if let download = modelDownloadStore.activeDownload {
            VStack(alignment: .leading, spacing: KnowraaSpacing.md) {
                HStack(alignment: .top, spacing: KnowraaSpacing.md) {
                    KSpinner()
                        .padding(.top, KnowraaSpacing.xs)

                    VStack(alignment: .leading, spacing: KnowraaSpacing.xs) {
                        Text(download.title)
                            .font(.knowraaBodyMd.weight(.medium))
                            .foregroundStyle(Color.textPrimary)
                            .lineLimit(ModelDownloadPopupMetrics.titleLineLimit)

                        Text(download.subtitle)
                            .font(.knowraaBodySm)
                            .foregroundStyle(Color.textSecondary)
                            .lineLimit(ModelDownloadPopupMetrics.subtitleLineLimit)
                    }
                }

                KProgressBar(value: download.progress)
                    .frame(maxWidth: .infinity)

                HStack {
                    if download.showsByteProgress && download.totalGB > 0 {
                        Text(
                            "\(download.downloadedGB, specifier: "%.2f") GB of \(download.totalGB, specifier: "%.1f") GB"
                        )
                        .font(.knowraaMonoSm)
                        .foregroundStyle(Color.textMuted)
                    } else {
                        Text("Preparing models locally")
                            .font(.knowraaMonoSm)
                            .foregroundStyle(Color.textMuted)
                    }

                    Spacer()

                    Text("\(progressPercent(download.progress))%")
                        .font(.knowraaMonoSm)
                        .foregroundStyle(Color.knowraaTeal)
                }
            }
            .padding(KnowraaSpacing.lg)
            .frame(width: ModelDownloadPopupMetrics.width)
            .background(Color.knowraaCard)
            .clipShape(RoundedRectangle(cornerRadius: KnowraaRadius.xl, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: KnowraaRadius.xl, style: .continuous)
                    .stroke(Color.knowraaBorder, lineWidth: ModelDownloadPopupMetrics.borderWidth)
            )
            .shadow(
                color: Color.textMuted.opacity(KnowraaShadow.cardOpacity),
                radius: KnowraaShadow.cardRadius,
                y: KnowraaShadow.cardYOffset
            )
            .transition(.move(edge: .top).combined(with: .opacity))
        }
    }

    private func progressPercent(_ progress: Double) -> Int {
        Int((min(max(progress, 0), 1) * ModelDownloadPopupMetrics.percentScale).rounded())
    }
}

private enum ModelDownloadPopupMetrics {
    static let width: CGFloat = 320
    static let borderWidth: CGFloat = 1
    static let titleLineLimit = 2
    static let subtitleLineLimit = 3
    static let percentScale = 100.0
}
