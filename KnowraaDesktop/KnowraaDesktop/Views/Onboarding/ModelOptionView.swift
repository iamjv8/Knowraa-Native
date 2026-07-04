import SwiftUI

struct ModelOptionView: View {
    let model: ModelInfo
    let isSelected: Bool
    let onSelect: () -> Void

    @State private var isHovered = false

    var body: some View {
        Button(action: onSelect) {
            HStack(spacing: KnowraaSpacing.md) {
                VStack(alignment: .leading, spacing: KnowraaSpacing.xs) {
                    HStack(spacing: KnowraaSpacing.sm) {
                        Text(model.name)
                            .font(.knowraaBodyMd.weight(.medium))
                            .foregroundStyle(Color.textPrimary)
                            .lineLimit(ModelOptionMetrics.titleLineLimit)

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

                    Text(model.description)
                        .font(.knowraaBodySm)
                        .foregroundStyle(Color.textSecondary)
                        .lineLimit(ModelOptionMetrics.descriptionLineLimit)

                    HStack(spacing: KnowraaSpacing.sm) {
                        Text("\(model.sizeGb, specifier: "%.1f") GB")
                        Text("Minimum \(model.minRamGb) GB RAM")
                        if model.downloaded {
                            Text("Downloaded")
                        }
                    }
                    .font(.knowraaMonoSm)
                    .foregroundStyle(Color.textMuted)
                }

                Spacer()

                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.knowraaBodyMd)
                    .foregroundStyle(isSelected ? Color.knowraaTeal : Color.textMuted)
            }
            .padding(KnowraaSpacing.lg)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(backgroundColor)
            .clipShape(RoundedRectangle(cornerRadius: KnowraaRadius.xl, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: KnowraaRadius.xl, style: .continuous)
                    .stroke(borderColor, lineWidth: ModelOptionMetrics.borderWidth)
            )
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .animation(.knowraaFade, value: isHovered)
        .animation(.knowraaFade, value: isSelected)
    }

    private var backgroundColor: Color {
        if isSelected {
            return .knowraaTealDim
        }

        return isHovered ? .knowraaTealDim : .knowraaElevated
    }

    private var borderColor: Color {
        if isSelected {
            return .knowraaTeal
        }

        return isHovered ? .knowraaBorderBright : .knowraaBorder
    }
}

private enum ModelOptionMetrics {
    static let borderWidth: CGFloat = 1
    static let titleLineLimit = 1
    static let descriptionLineLimit = 2
}
