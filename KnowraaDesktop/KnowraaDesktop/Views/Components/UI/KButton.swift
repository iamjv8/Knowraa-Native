import SwiftUI

enum KButtonSize {
    case small
    case medium
    case large

    var horizontalPadding: CGFloat {
        switch self {
        case .small: return KnowraaSpacing.md
        case .medium: return KnowraaSpacing.lg
        case .large: return KnowraaSpacing.xl
        }
    }

    var verticalPadding: CGFloat {
        switch self {
        case .small: return KnowraaSpacing.xs
        case .medium: return KnowraaSpacing.sm
        case .large: return KnowraaSpacing.md
        }
    }

    var font: Font {
        switch self {
        case .small: return .knowraaCaption.weight(.medium)
        case .medium: return .knowraaBodyMd.weight(.medium)
        case .large: return .knowraaBodyLg.weight(.medium)
        }
    }
}

enum KButtonVariant {
    case primary
    case secondary
    case ghost
    case danger
}

struct KButton: View {
    let title: String
    let variant: KButtonVariant
    var size: KButtonSize = .medium
    var isLoading: Bool = false
    var isDisabled: Bool = false
    let action: () -> Void

    @State private var isHovered = false

    init(
        _ title: String,
        variant: KButtonVariant = .secondary,
        size: KButtonSize = .medium,
        isLoading: Bool = false,
        isDisabled: Bool = false,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.variant = variant
        self.size = size
        self.isLoading = isLoading
        self.isDisabled = isDisabled
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: KnowraaSpacing.sm) {
                if isLoading {
                    KSpinner(size: .small)
                }

                Text(title)
                    .font(size.font)
                    .foregroundStyle(labelColor)
            }
            .padding(.horizontal, size.horizontalPadding)
            .padding(.vertical, size.verticalPadding)
            .background(backgroundColor)
            .clipShape(RoundedRectangle(cornerRadius: KnowraaRadius.md, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: KnowraaRadius.md, style: .continuous)
                    .stroke(borderColor, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .disabled(isDisabled || isLoading)
        .onHover { isHovered = $0 }
        .animation(.knowraaFade, value: isHovered)
        .opacity(isDisabled ? 0.5 : 1)
    }

    private var labelColor: Color {
        switch variant {
        case .primary:
            return .textInverse
        case .secondary:
            return isHovered ? .textPrimary : .textSecondary
        case .ghost:
            return isHovered ? .knowraaTeal : .textSecondary
        case .danger:
            return isHovered ? .textInverse : .statusError
        }
    }

    private var backgroundColor: Color {
        switch variant {
        case .primary:
            return isHovered ? .knowraaBlue : .knowraaTeal
        case .secondary:
            return isHovered ? .knowraaTealDim.opacity(0.5) : .knowraaElevated
        case .ghost:
            return isHovered ? .knowraaTealDim.opacity(0.4) : .clear
        case .danger:
            return isHovered ? .statusError : .clear
        }
    }

    private var borderColor: Color {
        switch variant {
        case .primary:
            return .clear
        case .secondary:
            return isHovered ? .knowraaBorderBright : .knowraaBorder
        case .ghost:
            return .clear
        case .danger:
            return .statusError.opacity(isHovered ? 1 : 0.6)
        }
    }
}
