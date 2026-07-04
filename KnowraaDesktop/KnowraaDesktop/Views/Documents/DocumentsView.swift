import AppKit
import SwiftUI
import UniformTypeIdentifiers

struct DocumentsView: View {
    @Environment(DocumentStore.self) private var documentStore
    @State private var isDropTargeted = false

    private var columns: [GridItem] {
        [
            GridItem(
                .adaptive(minimum: 220, maximum: 280),
                spacing: KnowraaSpacing.lg
            )
        ]
    }

    var body: some View {
        ScrollView {
            VStack(spacing: KnowraaSpacing.xl) {
                header

                DropZoneView(isTargeted: $isDropTargeted, onDrop: upload, onBrowse: pickFiles)

                if documentStore.isLoading && documentStore.documents.isEmpty {
                    documentSkeletons
                } else if documentStore.documents.isEmpty {
                    EmptyDocumentsView {
                        pickFiles()
                    }
                } else {
                    LazyVGrid(columns: columns, spacing: KnowraaSpacing.lg) {
                        ForEach(documentStore.documents) { document in
                            DocumentCardView(document: document)
                        }
                    }
                }
            }
            .padding(KnowraaSpacing.xxl)
            .contentMaxWidth(KnowraaLayout.documentsContentMaxWidth)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.knowraaSurface)
        .task {
            await documentStore.loadDocuments()
        }
        .onReceive(NotificationCenter.default.publisher(for: .knowraaAddDocuments)) { _ in
            pickFiles()
        }
        .dropDestination(for: URL.self) { urls, _ in
            upload(urls)
            return true
        } isTargeted: { targeted in
            isDropTargeted = targeted
        }
    }

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: KnowraaSpacing.xs) {
                Text("Documents")
                    .font(.knowraaPageTitle)
                    .foregroundStyle(Color.textPrimary)

                Text("Upload and index files for private search.")
                    .font(.knowraaBodyMd)
                    .foregroundStyle(Color.textSecondary)
            }

            Spacer()

            KButton("Add Documents", variant: .primary) {
                pickFiles()
            }
        }
    }

    private var documentSkeletons: some View {
        LazyVGrid(columns: columns, spacing: KnowraaSpacing.lg) {
            ForEach(0..<6, id: \.self) { _ in
                SkeletonCard()
                    .frame(height: 160)
            }
        }
    }

    private func pickFiles() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = true
        panel.canChooseDirectories = false
        panel.allowedContentTypes = allowedContentTypes

        guard panel.runModal() == .OK else {
            return
        }

        upload(panel.urls)
    }

    private func upload(_ urls: [URL]) {
        Task {
            for url in urls {
                await documentStore.uploadFile(at: url)
            }
        }
    }

    private var allowedContentTypes: [UTType] {
        [
            .pdf,
            UTType(filenameExtension: "docx"),
            .plainText,
            UTType(filenameExtension: "md"),
        ].compactMap { $0 }
    }
}
