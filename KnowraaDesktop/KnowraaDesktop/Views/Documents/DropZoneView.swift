import SwiftUI

struct DropZoneView: View {
    @Binding var isTargeted: Bool
    let onDrop: ([URL]) -> Void
    var onBrowse: (() -> Void)?

    var body: some View {
        VStack(spacing: KnowraaSpacing.lg) {
            ZStack {
                Circle()
                    .fill(Color.knowraaTealDim.opacity(0.4))
                    .frame(width: 64, height: 64)

                Image(systemName: "arrow.down.doc.fill")
                    .font(.system(size: 24, weight: .medium))
                    .foregroundStyle(Color.knowraaTeal)
            }

            VStack(spacing: KnowraaSpacing.xs) {
                Text("Drop files here")
                    .font(.knowraaSectionTitle)
                    .foregroundStyle(Color.textPrimary)

                Text("PDF · DOCX · TXT · MD")
                    .font(.knowraaBodyMd)
                    .foregroundStyle(Color.textSecondary)
            }

            if let onBrowse {
                KButton("Browse Files", variant: .secondary, action: onBrowse)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, KnowraaSpacing.xxxl)
        .background(backgroundColor)
        .clipShape(RoundedRectangle(cornerRadius: KnowraaRadius.lg, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: KnowraaRadius.lg, style: .continuous)
                .strokeBorder(
                    borderColor,
                    style: StrokeStyle(
                        lineWidth: isTargeted ? 2 : 1.5,
                        dash: isTargeted ? [] : [8, 6]
                    )
                )
        )
        .dropDestination(for: URL.self) { urls, _ in
            onDrop(urls)
            return true
        } isTargeted: { targeted in
            isTargeted = targeted
        }
        .animation(.knowraaFade, value: isTargeted)
    }

    private var backgroundColor: Color {
        isTargeted ? Color.knowraaTealDim.opacity(0.3) : Color.knowraaCard.opacity(0.5)
    }

    private var borderColor: Color {
        isTargeted ? Color.knowraaTeal : Color.knowraaBorder
    }
}
