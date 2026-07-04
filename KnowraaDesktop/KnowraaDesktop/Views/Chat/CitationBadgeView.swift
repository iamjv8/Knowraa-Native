import SwiftUI

struct CitationBadgeView: View {
    let index: Int
    let onTap: () -> Void

    @State private var isHovered = false

    var body: some View {
        Button(action: onTap) {
            Text("\(index)")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(isHovered ? Color.textInverse : Color.knowraaTeal)
                .frame(minWidth: 20, minHeight: 20)
                .background(
                    Capsule()
                        .fill(isHovered ? Color.knowraaTeal : Color.knowraaTealDim)
                )
                .overlay(
                    Capsule()
                        .stroke(Color.knowraaTeal.opacity(isHovered ? 0 : 0.3), lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .animation(.knowraaFade, value: isHovered)
        .help("View source \(index)")
    }
}
