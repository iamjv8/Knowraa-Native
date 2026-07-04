import SwiftUI

struct KProgressBar: View {
    let value: Double
    var color: Color = .knowraaTeal

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Color.knowraaBorder)

                Capsule()
                    .fill(color)
                    .frame(width: proxy.size.width * clampedValue)
            }
        }
        .frame(height: KnowraaSpacing.xs)
        .animation(.linear, value: value)
    }

    private var clampedValue: Double {
        min(max(value, KProgressBounds.minimum), KProgressBounds.maximum)
    }
}

private enum KProgressBounds {
    static let minimum = 0.0
    static let maximum = 1.0
}
