import SwiftUI

extension Animation {
    static let knowraaFade = Animation.easeOut(duration: 0.15)
    static let knowraaSlide = Animation.easeOut(duration: 0.2)
    static let knowraaSpring = Animation.spring(response: 0.35, dampingFraction: 0.75)
    static let knowraaBreathe = Animation.easeInOut(duration: 4.0).repeatForever(autoreverses: true)
    static let knowraaPulse = Animation.easeInOut(duration: 0.8).repeatForever(autoreverses: true)
}
