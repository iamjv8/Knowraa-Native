import SwiftUI

struct SourceCardView: View {
    let index: Int
    let source: Source

    @State private var isHovered = false

    var body: some View {
        VStack(alignment: .leading, spacing: KnowraaSpacing.sm) {
            header
            scoreBar

            Rectangle()
                .fill(Color.knowraaBorder)
                .frame(height: SourceCardMetrics.dividerHeight)

            Text(source.text)
                .font(.knowraaMonoSm)
                .foregroundStyle(Color.textSecondary)
                .lineLimit(SourceCardMetrics.textLineLimit)
                .textSelection(.enabled)
        }
        .padding(KnowraaSpacing.md)
        .background(Color.knowraaElevated)
        .clipShape(RoundedRectangle(cornerRadius: KnowraaRadius.lg, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: KnowraaRadius.lg, style: .continuous)
                .stroke(borderColor, lineWidth: SourceCardMetrics.borderWidth)
        )
        .onHover { isHovered = $0 }
        .animation(.knowraaFade, value: isHovered)
    }

    private var header: some View {
        HStack(alignment: .top, spacing: KnowraaSpacing.sm) {
            citationLabel

            VStack(alignment: .leading, spacing: SourceCardMetrics.titleSpacing) {
                Text(source.filename)
                    .font(.knowraaBodyMd.weight(.medium))
                    .foregroundStyle(Color.textPrimary)
                    .lineLimit(SourceCardMetrics.filenameLineLimit)

                if source.pageNumber > SourceCardMetrics.unknownPage {
                    Text("Page \(source.pageNumber)")
                        .font(.knowraaBodySm)
                        .foregroundStyle(Color.textSecondary)
                }
            }

            Spacer()
        }
    }

    private var citationLabel: some View {
        Text("[\(index)]")
            .font(.knowraaBodySm.weight(.medium))
            .foregroundStyle(Color.knowraaTeal)
            .padding(.horizontal, KnowraaSpacing.sm)
            .padding(.vertical, SourceCardMetrics.citationVerticalPadding)
            .background(Color.knowraaTealDim)
            .clipShape(RoundedRectangle(cornerRadius: KnowraaRadius.sm, style: .continuous))
    }

    private var scoreBar: some View {
        HStack(spacing: KnowraaSpacing.sm) {
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.knowraaBorder)
                        .frame(height: SourceCardMetrics.scoreBarHeight)

                    Capsule()
                        .fill(scoreColor)
                        .frame(width: geometry.size.width * clampedScore, height: SourceCardMetrics.scoreBarHeight)
                }
            }
            .frame(height: SourceCardMetrics.scoreBarHeight)

            Text("\(matchPercent)% match")
                .font(.knowraaBodySm)
                .foregroundStyle(Color.textMuted)
                .fixedSize()
        }
    }

    private var scoreColor: Color {
        if source.score >= SourceCardMetrics.highScore {
            return .knowraaTeal
        }

        if source.score >= SourceCardMetrics.mediumScore {
            return .knowraaBlue
        }

        return .statusWarning
    }

    private var borderColor: Color {
        isHovered ? .knowraaBorderBright : .knowraaBorder
    }

    private var clampedScore: Double {
        min(max(source.score, SourceCardMetrics.minimumScore), SourceCardMetrics.maximumScore)
    }

    private var matchPercent: Int {
        Int((clampedScore * SourceCardMetrics.percentMultiplier).rounded())
    }
}

private enum SourceCardMetrics {
    static let borderWidth: CGFloat = 1
    static let dividerHeight: CGFloat = 1
    static let scoreBarHeight: CGFloat = 4
    static let titleSpacing: CGFloat = 2
    static let citationVerticalPadding: CGFloat = 2
    static let textLineLimit = 6
    static let filenameLineLimit = 1
    static let unknownPage = 0
    static let highScore = 0.8
    static let mediumScore = 0.6
    static let minimumScore = 0.0
    static let maximumScore = 1.0
    static let percentMultiplier = 100.0
}
