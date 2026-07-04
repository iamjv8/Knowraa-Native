import SwiftUI

struct KSkeletonView: View {
    @State private var animating = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        LinearGradient(
            colors: [.knowraaCard, .knowraaElevated, .knowraaCard],
            startPoint: animating ? .leading : .trailing,
            endPoint: animating ? .trailing : .leading
        )
        .clipShape(RoundedRectangle(cornerRadius: KnowraaRadius.sm, style: .continuous))
        .onAppear {
            guard !reduceMotion else {
                animating = false
                return
            }

            withAnimation(.linear(duration: KSkeletonTiming.duration).repeatForever(autoreverses: true)) {
                animating = true
            }
        }
    }
}

struct SkeletonLine: View {
    let width: CGFloat

    var body: some View {
        KSkeletonView()
            .frame(width: width, height: KnowraaSpacing.md)
    }
}

struct SkeletonCard: View {
    var body: some View {
        VStack(alignment: .leading, spacing: KnowraaSpacing.md) {
            SkeletonLine(width: KSkeletonMetrics.titleWidth)
            SkeletonLine(width: KSkeletonMetrics.bodyWidth)
            SkeletonLine(width: KSkeletonMetrics.detailWidth)
        }
        .padding(KnowraaSpacing.lg)
        .knowraaCard()
    }
}

private enum KSkeletonTiming {
    static let duration = 1.2
}

private enum KSkeletonMetrics {
    static let titleWidth: CGFloat = 180
    static let bodyWidth: CGFloat = 260
    static let detailWidth: CGFloat = 120
}
