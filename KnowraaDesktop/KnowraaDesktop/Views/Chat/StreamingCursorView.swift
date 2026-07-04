import SwiftUI

struct StreamingCursorView: View {
    @State private var visible = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Rectangle()
            .fill(Color.knowraaTeal)
            .frame(width: StreamingCursorMetrics.width, height: StreamingCursorMetrics.height)
            .opacity(visible ? StreamingCursorMetrics.visibleOpacity : StreamingCursorMetrics.hiddenOpacity)
            .onAppear {
                guard !reduceMotion else {
                    visible = true
                    return
                }

                withAnimation(.easeInOut(duration: StreamingCursorMetrics.duration).repeatForever()) {
                    visible = false
                }
            }
    }
}

private enum StreamingCursorMetrics {
    static let width: CGFloat = 2
    static let height: CGFloat = 16
    static let duration = 0.6
    static let visibleOpacity = 1.0
    static let hiddenOpacity = 0.0
}
