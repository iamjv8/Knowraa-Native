import SwiftUI

enum KSpinnerSize {
    case small
    case medium
    case large

    var controlSize: ControlSize {
        switch self {
        case .small:
            return .small
        case .medium:
            return .regular
        case .large:
            return .large
        }
    }
}

struct KSpinner: View {
    var size: KSpinnerSize = .medium

    var body: some View {
        ProgressView()
            .progressViewStyle(.circular)
            .controlSize(size.controlSize)
            .tint(Color.knowraaTeal)
    }
}
