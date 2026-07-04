import Foundation
import Observation

@Observable
final class DocumentStore {
    var documents: [KnowraaDocument] = []
    var isLoading = false

    @MainActor
    func loadDocuments() async {
        isLoading = true
        defer { isLoading = false }

        guard let documents = try? await APIClient.shared.listDocuments() else {
            return
        }

        self.documents = documents
    }

    @MainActor
    func uploadFile(at url: URL) async {
        guard let response = try? await APIClient.shared.uploadDocument(fileURL: url) else {
            return
        }

        let placeholder = KnowraaDocument(
            id: response.docId,
            filename: response.filename,
            status: DocumentStatusEnum(rawValue: response.status) ?? .pending,
            chunkCount: 0,
            fileSize: fileSize(at: url),
            createdAt: Date()
        )
        documents.append(placeholder)
        ToastManager.shared.show("Uploading...", style: .success)

        await pollStatus(docId: response.docId)
    }

    @MainActor
    func deleteDocument(_ id: String) async {
        try? await APIClient.shared.deleteDocument(id)
        documents.removeAll { $0.id == id }
    }

    @MainActor
    private func pollStatus(docId: String) async {
        while documents.contains(where: { $0.id == docId }) {
            try? await Task.sleep(nanoseconds: 1_500_000_000)

            guard let status = try? await APIClient.shared.documentStatus(docId) else {
                continue
            }

            guard let index = documents.firstIndex(where: { $0.id == docId }) else {
                break
            }

            documents[index].status = status.status
            documents[index].chunkCount = status.chunkCount ?? documents[index].chunkCount

            if status.status == .indexed || status.status == .error {
                break
            }
        }
    }

    private func fileSize(at url: URL) -> Int {
        guard let attributes = try? FileManager.default.attributesOfItem(atPath: url.path),
              let size = attributes[.size] as? NSNumber else {
            return 0
        }

        return size.intValue
    }
}
