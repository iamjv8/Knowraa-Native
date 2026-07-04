import SwiftUI

enum KIconButtonSize {
    case small
    case medium
    case large

    var dimension: CGFloat {
        switch self {
        case .small: return 28
        case .medium: return 32
        case .large: return 40
        }
    }

    var iconFont: Font {
        switch self {
        case .small: return .knowraaBodySm.weight(.medium)
        case .medium: return .knowraaBodyMd.weight(.medium)
        case .large: return .knowraaBodyLg.weight(.medium)
        }
    }
}

struct KIconButton: View {
    let icon: String
    var size: KIconButtonSize = .medium
    var help: String?
    let action: () -> Void

    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(size.iconFont)
                .foregroundStyle(isHovered ? Color.textPrimary : Color.textSecondary)
                .frame(width: size.dimension, height: size.dimension)
                .background(
                    RoundedRectangle(cornerRadius: KnowraaRadius.md, style: .continuous)
                        .fill(isHovered ? Color.knowraaElevated : Color.clear)
                )
        }
        .buttonStyle(.plain)
        .help(help ?? "")
        .onHover { isHovered = $0 }
        .animation(.knowraaFade, value: isHovered)
    }
}
