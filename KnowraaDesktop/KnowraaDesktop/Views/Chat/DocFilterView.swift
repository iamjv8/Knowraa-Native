import SwiftUI

struct DocFilterView: View {
    @Environment(ChatStore.self) private var chatStore
    @Environment(DocumentStore.self) private var documentStore

    @State private var isPopoverPresented = false
    @State private var isHovered = false

    var body: some View {
        Button {
            isPopoverPresented.toggle()
        } label: {
            Text(filterLabel)
                .font(.knowraaBodyMd)
                .foregroundStyle(isHovered ? Color.textPrimary : Color.textSecondary)
                .padding(.horizontal, KnowraaSpacing.md)
                .padding(.vertical, KnowraaSpacing.sm)
                .background(isHovered ? Color.knowraaElevated : Color.knowraaCard)
                .clipShape(RoundedRectangle(cornerRadius: KnowraaRadius.md, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: KnowraaRadius.md, style: .continuous)
                        .stroke(Color.knowraaBorder, lineWidth: DocFilterMetrics.borderWidth)
                )
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .animation(.knowraaFade, value: isHovered)
        .help(filterLabel)
        .popover(isPresented: $isPopoverPresented, arrowEdge: .bottom) {
            popoverContent
        }
        .task {
            if documentStore.documents.isEmpty {
                await documentStore.loadDocuments()
            }
        }
    }

    private var filterLabel: String {
        if chatStore.selectedDocIds.isEmpty {
            return "All documents ▾"
        }

        return "\(chatStore.selectedDocIds.count) documents ▾"
    }

    private var popoverContent: some View {
        VStack(alignment: .leading, spacing: KnowraaSpacing.sm) {
            Button {
                chatStore.selectedDocIds = []
            } label: {
                filterRow(
                    checked: chatStore.selectedDocIds.isEmpty,
                    title: "All documents",
                    status: nil
                )
            }
            .buttonStyle(.plain)

            Rectangle()
                .fill(Color.knowraaBorder)
                .frame(height: DocFilterMetrics.borderWidth)

            ScrollView {
                LazyVStack(alignment: .leading, spacing: KnowraaSpacing.sm) {
                    ForEach(indexedDocuments) { document in
                        Button {
                            toggle(document)
                        } label: {
                            filterRow(
                                checked: chatStore.selectedDocIds.contains(document.id),
                                title: document.filename,
                                status: document.status
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .frame(maxHeight: DocFilterMetrics.maxListHeight)
        }
        .padding(KnowraaSpacing.md)
        .frame(width: DocFilterMetrics.popoverWidth)
        .background(Color.knowraaCard)
    }

    private var indexedDocuments: [KnowraaDocument] {
        documentStore.documents.filter { $0.status == .indexed }
    }

    private func filterRow(checked: Bool, title: String, status: DocumentStatusEnum?) -> some View {
        HStack(spacing: KnowraaSpacing.sm) {
            Image(systemName: checked ? "checkmark.square" : "square")
                .font(.knowraaBodyMd)
                .foregroundStyle(checked ? Color.knowraaTeal : Color.textMuted)

            Text(title)
                .font(.knowraaBodyMd)
                .foregroundStyle(Color.textSecondary)
                .lineLimit(DocFilterMetrics.filenameLineLimit)

            Spacer()

            if let status {
                KBadge(status: status)
            }
        }
        .padding(.horizontal, KnowraaSpacing.sm)
        .padding(.vertical, KnowraaSpacing.xs)
        .contentShape(Rectangle())
    }

    private func toggle(_ document: KnowraaDocument) {
        if chatStore.selectedDocIds.contains(document.id) {
            chatStore.selectedDocIds.removeAll { $0 == document.id }
        } else {
            chatStore.selectedDocIds.append(document.id)
        }
    }
}

private enum DocFilterMetrics {
    static let borderWidth: CGFloat = 1
    static let popoverWidth: CGFloat = 320
    static let maxListHeight: CGFloat = 320
    static let filenameLineLimit = 1
}
