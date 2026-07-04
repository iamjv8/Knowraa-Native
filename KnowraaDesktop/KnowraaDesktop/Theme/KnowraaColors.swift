import SwiftUI

extension Color {
    static let knowraaBase = Color("KnowraaBase")
    static let knowraaSurface = Color("KnowraaSurface")
    static let knowraaCard = Color("KnowraaCard")
    static let knowraaElevated = Color("KnowraaElevated")
    static let knowraaBorder = Color("KnowraaBorder")
    static let knowraaBorderBright = Color("KnowraaBorderBright")

    static let knowraaTeal = Color("KnowraaTeal")
    static let knowraaTealDim = Color("KnowraaTealDim")
    static let knowraaTealGlow = Color("KnowraaTealGlow")
    static let knowraaBlue = Color("KnowraaBlue")

    static let textPrimary = Color("TextPrimary")
    static let textSecondary = Color("TextSecondary")
    static let textMuted = Color("TextMuted")
    static let textInverse = Color("TextInverse")

    static let statusSuccess = Color("StatusSuccess")
    static let statusWarning = Color("StatusWarning")
    static let statusError = Color("StatusError")
    static let statusIndexing = Color("StatusIndexing")
}

extension LinearGradient {
    static let knowraaGradient = LinearGradient(
        colors: [.knowraaTeal, .knowraaBlue],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
}
