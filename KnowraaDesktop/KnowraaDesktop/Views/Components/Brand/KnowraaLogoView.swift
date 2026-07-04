import SwiftUI

struct KnowraaLogoView: View {
    var isGenerating: Bool = false

    @State private var glowAmount: CGFloat = 0.3
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Image("KnowraaLogo")
            .resizable()
            .scaledToFit()
            .padding(KnowraaSpacing.xs)
            .background(
                Circle()
                    .fill(Color.knowraaTealDim)
                    .opacity(glowAmount)
            )
            .shadow(
                color: Color.knowraaTeal.opacity(glowAmount),
                radius: LogoMetrics.shadowRadius * glowAmount
            )
            .accessibilityLabel("Knowraa")
            .onAppear {
                startAnimation()
            }
            .onChange(of: isGenerating) { _, _ in
                startAnimation()
            }
            .onChange(of: reduceMotion) { _, _ in
                startAnimation()
            }
    }

    private func startAnimation() {
        guard !reduceMotion else {
            glowAmount = LogoMetrics.reducedMotionGlow
            return
        }

        withAnimation(isGenerating ? .knowraaPulse : .knowraaBreathe) {
            glowAmount = isGenerating ? LogoMetrics.generatingGlow : LogoMetrics.idleGlow
        }
    }
}

private enum LogoMetrics {
    static let shadowRadius: CGFloat = 22
    static let reducedMotionGlow: CGFloat = 0.45
    static let idleGlow: CGFloat = 0.65
    static let generatingGlow: CGFloat = 1.0
}

#Preview("Idle") {
    KnowraaLogoView(isGenerating: false)
        .frame(width: 96, height: 96)
        .padding(KnowraaSpacing.xxl)
        .background(Color.knowraaBase)
}

#Preview("Generating") {
    KnowraaLogoView(isGenerating: true)
        .frame(width: 96, height: 96)
        .padding(KnowraaSpacing.xxl)
        .background(Color.knowraaBase)
}
