import SwiftUI

struct DownloadProgressView: View {
    let modelName: String
    let progress: Double
    let downloadedGB: Double
    let totalGB: Double

    var body: some View {
        VStack(spacing: KnowraaSpacing.md) {
            KSpinner()
                .padding(.bottom, KnowraaSpacing.xs)

            VStack(spacing: KnowraaSpacing.xs) {
                Text("Downloading \(modelName)")
                    .font(.knowraaBodyMd.weight(.medium))
                    .foregroundStyle(Color.textPrimary)
                    .lineLimit(DownloadProgressMetrics.titleLineLimit)

                Text("Keep Knowraa open while the model downloads.")
                    .font(.knowraaBodySm)
                    .foregroundStyle(Color.textSecondary)
                    .multilineTextAlignment(.center)
            }

            KProgressBar(value: progress)
                .frame(maxWidth: .infinity)
                .padding(.top, KnowraaSpacing.sm)

            HStack {
                Text("\(downloadedGB, specifier: "%.2f") GB of \(totalGB, specifier: "%.1f") GB")
                    .font(.knowraaMonoSm)
                    .foregroundStyle(Color.textMuted)

                Spacer()

                Text("\(progressPercent)%")
                    .font(.knowraaMonoSm)
                    .foregroundStyle(Color.knowraaTeal)
            }
        }
        .padding(KnowraaSpacing.lg)
        .frame(maxWidth: .infinity)
        .background(Color.knowraaElevated)
        .clipShape(RoundedRectangle(cornerRadius: KnowraaRadius.xl, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: KnowraaRadius.xl, style: .continuous)
                .stroke(Color.knowraaBorder, lineWidth: DownloadProgressMetrics.borderWidth)
        )
    }

    private var progressPercent: Int {
        Int((min(max(progress, DownloadProgressMetrics.minimumProgress), DownloadProgressMetrics.maximumProgress) * DownloadProgressMetrics.percentScale).rounded())
    }
}

private enum DownloadProgressMetrics {
    static let borderWidth: CGFloat = 1
    static let titleLineLimit = 1
    static let minimumProgress = 0.0
    static let maximumProgress = 1.0
    static let percentScale = 100.0
}
