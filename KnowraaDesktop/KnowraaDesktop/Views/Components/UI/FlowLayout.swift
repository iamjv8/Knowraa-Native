import SwiftUI

struct FlowLayout: Layout {
    var horizontalSpacing: CGFloat = 4
    var verticalSpacing: CGFloat = 6

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard let maxWidth = proposal.width, maxWidth.isFinite, maxWidth > 0 else {
            return CGSize(width: proposal.width ?? 0, height: proposal.height ?? 0)
        }

        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0

        for subview in subviews {
            let remainingWidth = max(maxWidth - x, 0)
            let size = subview.sizeThatFits(
                ProposedViewSize(width: remainingWidth, height: proposal.height)
            )

            if x > 0, x + size.width > maxWidth {
                x = 0
                y += rowHeight + verticalSpacing
                rowHeight = 0

                let wrappedSize = subview.sizeThatFits(
                    ProposedViewSize(width: maxWidth, height: proposal.height)
                )
                rowHeight = wrappedSize.height
                x = wrappedSize.width + horizontalSpacing
                continue
            }

            rowHeight = max(rowHeight, size.height)
            x += size.width + horizontalSpacing
        }

        return CGSize(width: maxWidth, height: y + rowHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let maxWidth = bounds.width
        var x = bounds.minX
        var y = bounds.minY
        var rowHeight: CGFloat = 0

        for subview in subviews {
            let remainingWidth = max(maxWidth - (x - bounds.minX), 0)
            var size = subview.sizeThatFits(
                ProposedViewSize(width: remainingWidth, height: proposal.height)
            )

            if x > bounds.minX, x + size.width > bounds.maxX {
                x = bounds.minX
                y += rowHeight + verticalSpacing
                rowHeight = 0

                size = subview.sizeThatFits(
                    ProposedViewSize(width: maxWidth, height: proposal.height)
                )
            }

            subview.place(
                at: CGPoint(x: x, y: y),
                proposal: ProposedViewSize(width: min(size.width, maxWidth), height: size.height)
            )

            rowHeight = max(rowHeight, size.height)
            x += size.width + horizontalSpacing
        }
    }
}
