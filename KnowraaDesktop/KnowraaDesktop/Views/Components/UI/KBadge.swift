import SwiftUI

struct KBadge: View {
    let status: DocumentStatusEnum

    var body: some View {
        Text(label)
            .font(.knowraaLabel)
            .textCase(.uppercase)
            .foregroundStyle(textColor)
            .padding(.horizontal, KnowraaSpacing.sm)
            .padding(.vertical, KnowraaSpacing.xs)
            .background(Capsule().fill(backgroundColor))
    }

    private var label: String {
        switch status {
        case .pending:
            return "Queued"
        case .indexing:
            return "Indexing..."
        case .indexed:
            return "Indexed"
        case .error:
            return "Error"
        }
    }

    private var textColor: Color {
        switch status {
        case .pending:
            return .textSecondary
        case .indexing:
            return .statusIndexing
        case .indexed:
            return .statusSuccess
        case .error:
            return .statusError
        }
    }

    private var backgroundColor: Color {
        switch status {
        case .pending:
            return .knowraaCard
        case .indexing:
            return .knowraaBlue.opacity(KBadgeOpacity.subtle)
        case .indexed:
            return .knowraaTealDim
        case .error:
            return .statusError.opacity(KBadgeOpacity.subtle)
        }
    }
}

private enum KBadgeOpacity {
    static let subtle = 0.15
}
