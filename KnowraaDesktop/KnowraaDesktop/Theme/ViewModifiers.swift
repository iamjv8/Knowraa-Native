import SwiftUI

struct KnowraaCard: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(Color.knowraaCard)
            .clipShape(RoundedRectangle(cornerRadius: KnowraaRadius.xl, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: KnowraaRadius.xl, style: .continuous)
                    .stroke(Color.knowraaBorder)
            )
            .shadow(
                color: Color.textMuted.opacity(KnowraaShadow.cardOpacity),
                radius: KnowraaShadow.cardRadius,
                y: KnowraaShadow.cardYOffset
            )
    }
}

struct KnowraaSurface: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(Color.knowraaSurface)
            .clipShape(RoundedRectangle(cornerRadius: KnowraaRadius.xl, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: KnowraaRadius.xl, style: .continuous)
                    .stroke(Color.knowraaBorder)
            )
    }
}

enum KnowraaShadow {
    static let cardOpacity = 0.12
    static let cardRadius: CGFloat = 24
    static let cardYOffset: CGFloat = 12
    static let floatingOpacity = 0.16
    static let floatingRadius: CGFloat = 36
    static let floatingYOffset: CGFloat = 18
}

struct KnowraaSettingsGroup: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(KnowraaSpacing.xl)
            .background(Color.knowraaCard)
            .clipShape(RoundedRectangle(cornerRadius: KnowraaRadius.lg, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: KnowraaRadius.lg, style: .continuous)
                    .stroke(Color.knowraaBorder, lineWidth: 1)
            )
    }
}

struct ContentMaxWidth: ViewModifier {
    let maxWidth: CGFloat

    func body(content: Content) -> some View {
        content
            .frame(maxWidth: maxWidth)
            .frame(maxWidth: .infinity)
    }
}

extension View {
    func knowraaCard() -> some View {
        modifier(KnowraaCard())
    }

    func knowraaSurface() -> some View {
        modifier(KnowraaSurface())
    }

    func knowraaSettingsGroup() -> some View {
        modifier(KnowraaSettingsGroup())
    }

    func contentMaxWidth(_ width: CGFloat) -> some View {
        modifier(ContentMaxWidth(maxWidth: width))
    }
}
