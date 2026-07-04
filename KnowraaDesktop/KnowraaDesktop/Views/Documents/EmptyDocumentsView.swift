import SwiftUI

struct EmptyDocumentsView: View {
    let onAddDocuments: () -> Void

    var body: some View {
        VStack(spacing: KnowraaSpacing.lg) {
            documentIllustration

            Text("No documents yet")
                .font(.knowraaDisplaySm)
                .foregroundStyle(Color.textPrimary)

            Text("Upload PDFs, DOCX files, notes, or markdown documents to start asking grounded questions.")
                .font(.knowraaBodyMd)
                .foregroundStyle(Color.textSecondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: EmptyDocumentsMetrics.descriptionWidth)

            KButton("Add your first document", variant: .primary, action: onAddDocuments)
        }
        .padding(KnowraaSpacing.xxxl)
        .frame(maxWidth: .infinity)
    }

    private var documentIllustration: some View {
        ZStack {
            RoundedRectangle(cornerRadius: KnowraaRadius.md, style: .continuous)
                .fill(Color.knowraaCard)
                .frame(width: EmptyDocumentsMetrics.backCardWidth, height: EmptyDocumentsMetrics.cardHeight)
                .offset(x: -KnowraaSpacing.lg, y: KnowraaSpacing.md)

            RoundedRectangle(cornerRadius: KnowraaRadius.md, style: .continuous)
                .fill(Color.knowraaElevated)
                .frame(width: EmptyDocumentsMetrics.middleCardWidth, height: EmptyDocumentsMetrics.cardHeight)
                .offset(x: KnowraaSpacing.md, y: KnowraaSpacing.sm)

            RoundedRectangle(cornerRadius: KnowraaRadius.md, style: .continuous)
                .fill(LinearGradient.knowraaGradient)
                .frame(width: EmptyDocumentsMetrics.frontCardWidth, height: EmptyDocumentsMetrics.cardHeight)
                .overlay(
                    RoundedRectangle(cornerRadius: KnowraaRadius.md, style: .continuous)
                        .stroke(Color.knowraaTealGlow, lineWidth: EmptyDocumentsMetrics.borderWidth)
                )
        }
        .frame(width: EmptyDocumentsMetrics.illustrationWidth, height: EmptyDocumentsMetrics.illustrationHeight)
    }
}

private enum EmptyDocumentsMetrics {
    static let descriptionWidth: CGFloat = 300
    static let illustrationWidth: CGFloat = 140
    static let illustrationHeight: CGFloat = 104
    static let cardHeight: CGFloat = 80
    static let backCardWidth: CGFloat = 88
    static let middleCardWidth: CGFloat = 96
    static let frontCardWidth: CGFloat = 104
    static let borderWidth: CGFloat = 1
}
