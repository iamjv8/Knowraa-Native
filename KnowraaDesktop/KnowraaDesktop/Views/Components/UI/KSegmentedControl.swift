import SwiftUI

struct KSegmentedControl: View {
    let options: [String]
    @Binding var selected: String

    var body: some View {
        HStack(spacing: KSegmentMetrics.spacing) {
            ForEach(Array(options.enumerated()), id: \.element) { index, option in
                KSegmentButton(
                    option: option,
                    isSelected: selected == option,
                    action: { selected = option }
                )

                if index < options.count - KSegmentMetrics.lastIndexOffset {
                    Rectangle()
                        .fill(Color.knowraaBorder)
                        .frame(width: KSegmentMetrics.separatorWidth)
                }
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: KnowraaRadius.md, style: .continuous))
        .background(Color.knowraaElevated)
        .overlay(
            RoundedRectangle(cornerRadius: KnowraaRadius.md, style: .continuous)
                .stroke(Color.knowraaBorder, lineWidth: KSegmentMetrics.borderWidth)
        )
        .animation(.knowraaFade, value: selected)
    }
}

private struct KSegmentButton: View {
    let option: String
    let isSelected: Bool
    let action: () -> Void

    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            Text(option)
                .font(.knowraaBodyMd)
                .foregroundStyle(isSelected ? Color.knowraaTeal : Color.textSecondary)
                .padding(.horizontal, KnowraaSpacing.lg)
                .padding(.vertical, KnowraaSpacing.sm)
                .background(backgroundColor)
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .animation(.knowraaFade, value: isHovered)
    }

    private var backgroundColor: Color {
        if isSelected {
            return .knowraaTealDim.opacity(0.6)
        }

        return isHovered ? .knowraaElevated.opacity(0.5) : .clear
    }
}

private enum KSegmentMetrics {
    static let spacing: CGFloat = 0
    static let separatorWidth: CGFloat = 1
    static let borderWidth: CGFloat = 1
    static let lastIndexOffset = 1
}
