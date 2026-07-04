import Observation
import SwiftUI

@MainActor
@Observable
final class ToastManager {
    static let shared = ToastManager()

    struct Toast: Identifiable {
        let id = UUID()
        let message: String
        let style: ToastStyle
    }

    enum ToastStyle {
        case success
        case error
    }

    var toasts: [Toast] = []

    private init() {}

    func show(_ message: String, style: ToastStyle = .success) {
        let toast = Toast(message: message, style: style)

        withAnimation(.knowraaSlide) {
            toasts.insert(toast, at: KToastMetrics.newestToastIndex)
            toasts = Array(toasts.prefix(KToastMetrics.maxVisibleToasts))
        }

        Task {
            try? await Task.sleep(nanoseconds: KToastTiming.autoDismissNanoseconds)
            dismiss(toast.id)
        }
    }

    private func dismiss(_ id: UUID) {
        withAnimation(.knowraaSlide) {
            toasts.removeAll { $0.id == id }
        }
    }
}

struct KToastOverlay: View {
    @State private var toastManager = ToastManager.shared

    var body: some View {
        VStack(spacing: KnowraaSpacing.sm) {
            ForEach(toastManager.toasts) { toast in
                KToastView(toast: toast)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .padding(.bottom, KnowraaSpacing.xxl)
        .frame(maxWidth: .infinity)
        .animation(.knowraaSlide, value: toastManager.toasts.count)
        .allowsHitTesting(false)
        .zIndex(KToastMetrics.zIndex)
    }
}

private struct KToastView: View {
    let toast: ToastManager.Toast

    var body: some View {
        HStack(spacing: KToastMetrics.spacing) {
            Text(toast.message)
                .font(.knowraaBodyMd)
                .foregroundStyle(Color.textPrimary)
                .lineLimit(KToastMetrics.messageLineLimit)
                .padding(.leading, KnowraaSpacing.lg)
                .padding(.trailing, KnowraaSpacing.lg)
                .padding(.vertical, KnowraaSpacing.md)
        }
        .frame(maxWidth: KToastMetrics.maxWidth, alignment: .leading)
        .background(Color.knowraaCard)
        .clipShape(RoundedRectangle(cornerRadius: KnowraaRadius.md, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: KnowraaRadius.md, style: .continuous)
                .stroke(Color.knowraaBorder, lineWidth: KToastMetrics.borderWidth)
        )
        .overlay(alignment: .leading) {
            Rectangle()
                .fill(accentColor)
                .frame(width: KToastMetrics.accentWidth)
        }
    }

    private var accentColor: Color {
        switch toast.style {
        case .success:
            return .statusSuccess
        case .error:
            return .statusError
        }
    }
}

private enum KToastTiming {
    static let autoDismissNanoseconds: UInt64 = 4_000_000_000
}

private enum KToastMetrics {
    static let newestToastIndex = 0
    static let maxVisibleToasts = 3
    static let maxWidth: CGFloat = 420
    static let spacing: CGFloat = 0
    static let accentWidth: CGFloat = KnowraaSpacing.xs
    static let borderWidth: CGFloat = 1
    static let messageLineLimit = 2
    static let zIndex = 1.0
}
