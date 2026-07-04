import SwiftUI

struct PlaceholderScreen: View {
    let title: String
    let subtitle: String

    var body: some View {
        VStack(spacing: KnowraaSpacing.md) {
            Text(title)
                .font(.knowraaDisplayLg)
                .foregroundStyle(Color.textPrimary)

            Text(subtitle)
                .font(.knowraaBodyMd)
                .foregroundStyle(Color.textSecondary)
                .multilineTextAlignment(.center)
        }
        .padding(KnowraaSpacing.xxxl)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.knowraaSurface)
    }
}
