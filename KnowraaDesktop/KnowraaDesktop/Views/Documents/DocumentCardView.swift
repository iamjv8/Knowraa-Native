import AppKit
import Quartz
import SwiftUI

struct DocumentCardView: View {
    let document: KnowraaDocument

    @Environment(DocumentStore.self) private var documentStore
    @State private var isHovered = false
    @State private var showDeleteConfirm = false

    var body: some View {
        VStack(alignment: .leading, spacing: KnowraaSpacing.md) {
            topRow
            documentInfo

            Spacer()

            bottomStatus
        }
        .padding(KnowraaSpacing.lg)
        .frame(minHeight: 150)
        .background(Color.knowraaCard)
        .clipShape(RoundedRectangle(cornerRadius: KnowraaRadius.lg, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: KnowraaRadius.lg, style: .continuous)
                .stroke(borderColor, lineWidth: 1)
        )
        .scaleEffect(isHovered ? 1.01 : 1.0)
        .shadow(
            color: isHovered ? Color.black.opacity(KnowraaElevation.subtleOpacity) : .clear,
            radius: KnowraaElevation.subtleRadius,
            y: KnowraaElevation.subtleYOffset
        )
        .onHover { isHovered = $0 }
        .animation(.knowraaFade, value: isHovered)
        .confirmationDialog(
            "Delete \(document.filename)?",
            isPresented: $showDeleteConfirm,
            titleVisibility: .visible
        ) {
            Button("Delete", role: .destructive) {
                Task {
                    await documentStore.deleteDocument(document.id)
                }
            }
        } message: {
            Text("This removes the document and its search index.")
        }
    }

    private var topRow: some View {
        HStack(alignment: .top) {
            Image(systemName: fileIcon)
                .font(.knowraaDisplaySm)
                .foregroundStyle(fileIconColor)
                .frame(width: DocumentCardMetrics.iconTileSize, height: DocumentCardMetrics.iconTileSize)
                .background(Color.knowraaElevated)
                .clipShape(RoundedRectangle(cornerRadius: KnowraaRadius.md, style: .continuous))

            Spacer()

            Menu {
                Button("Re-index") {
                    Task {
                        try? await APIClient.shared.reindexDocument(document.id)
                        await documentStore.loadDocuments()
                    }
                }

                Divider()

                Button("Delete", role: .destructive) {
                    showDeleteConfirm = true
                }
            } label: {
                Image(systemName: "ellipsis")
                    .font(.knowraaBodyMd.weight(.semibold))
                    .foregroundStyle(Color.textMuted)
                    .frame(width: DocumentCardMetrics.menuButtonSize, height: DocumentCardMetrics.menuButtonSize)
            }
            .menuStyle(.borderlessButton)
            .onHover { isHovered = $0 }
            .help("Document actions")
        }
    }

    private var documentInfo: some View {
        VStack(alignment: .leading, spacing: KnowraaSpacing.xs) {
            Text(document.filename)
                .font(.knowraaBodyMd.weight(.medium))
                .foregroundStyle(Color.textPrimary)
                .lineLimit(DocumentCardMetrics.filenameLineLimit)

            Text(formattedFileSize)
                .font(.knowraaBodySm)
                .foregroundStyle(Color.textMuted)
        }
    }

    private var bottomStatus: some View {
        VStack(alignment: .leading, spacing: KnowraaSpacing.sm) {
            KBadge(status: document.status)

            if document.status == .indexing {
                IngestionProgressView(docId: document.id, filename: document.filename)
            } else if document.status == .indexed {
                Text("\(document.chunkCount) chunks")
                    .font(.knowraaMonoSm)
                    .foregroundStyle(Color.textMuted)
            }

            Text(document.createdAt.formatted(.relative(presentation: .named)))
                .font(.knowraaBodySm)
                .foregroundStyle(Color.textMuted)
        }
    }

    private var fileIcon: String {
        switch fileExtension {
        case "pdf":
            return "doc.richtext"
        case "docx":
            return "doc.text"
        default:
            return "doc.plaintext"
        }
    }

    private var fileIconColor: Color {
        switch fileExtension {
        case "pdf":
            return Color.statusError.opacity(DocumentCardMetrics.pdfIconOpacity)
        case "docx":
            return .knowraaBlue
        default:
            return .knowraaTeal
        }
    }

    private var fileExtension: String {
        document.filename.split(separator: ".").last?.lowercased() ?? ""
    }

    private var originalFileURL: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent(".knowraa")
            .appendingPathComponent("documents")
            .appendingPathComponent(document.id)
            .appendingPathComponent("original\(fileExtensionWithDot)")
    }

    private var fileExtensionWithDot: String {
        fileExtension.isEmpty ? "" : ".\(fileExtension)"
    }

    private var formattedFileSize: String {
        ByteCountFormatter.string(fromByteCount: Int64(document.fileSize), countStyle: .file)
    }

    private var borderColor: Color {
        isHovered ? .knowraaBorderBright : .knowraaBorder
    }

    private func previewDocument() {
        let fileURL = originalFileURL

        guard QuickLookPreviewPresenter.shared.preview(url: fileURL) else {
            NSWorkspace.shared.open(fileURL)
            return
        }
    }
}

private enum DocumentCardMetrics {
    static let minHeight: CGFloat = 160
    static let borderWidth: CGFloat = 1
    static let menuButtonSize: CGFloat = 24
    static let filenameLineLimit = 2
    static let shadowOpacity = 0.3
    static let shadowRadius: CGFloat = 18
    static let shadowYOffset: CGFloat = 10
    static let pdfIconOpacity = 0.8
    static let noPreviewItems = 0
    static let previewItemCount = 1
    static let iconTileSize: CGFloat = 42
}

private final class QuickLookPreviewPresenter: NSObject, QLPreviewPanelDataSource {
    static let shared = QuickLookPreviewPresenter()

    private var previewURL: URL?

    func preview(url: URL) -> Bool {
        guard FileManager.default.fileExists(atPath: url.path),
              let panel = QLPreviewPanel.shared() else {
            return false
        }

        previewURL = url
        panel.dataSource = self
        panel.reloadData()
        panel.makeKeyAndOrderFront(nil)
        return true
    }

    func numberOfPreviewItems(in panel: QLPreviewPanel!) -> Int {
        previewURL == nil ? DocumentCardMetrics.noPreviewItems : DocumentCardMetrics.previewItemCount
    }

    func previewPanel(_ panel: QLPreviewPanel!, previewItemAt index: Int) -> QLPreviewItem {
        previewURL! as NSURL
    }
}
