import Foundation

private let baseURL = "http://localhost:42001"

struct APIClient {
    static let shared = APIClient()

    private let session = URLSession.shared
    private let decoder: JSONDecoder = {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .custom { decoder in
            let container = try decoder.singleValueContainer()
            let value = try container.decode(String.self)

            if let date = APIClientDateFormatters.iso8601WithFractionalSeconds.date(from: value)
                ?? APIClientDateFormatters.iso8601.date(from: value)
                ?? APIClientDateFormatters.sqliteTimestamp.date(from: value) {
                return date
            }

            throw DecodingError.dataCorruptedError(
                in: container,
                debugDescription: "Unsupported date format: \(value)"
            )
        }
        return decoder
    }()
    private let encoder = JSONEncoder()

    private init() {}

    // MARK: - Health

    func health() async throws -> HealthResponse {
        try await get("/health")
    }

    // MARK: - Documents

    func listDocuments() async throws -> [KnowraaDocument] {
        try await get("/documents")
    }

    func deleteDocument(_ id: String) async throws {
        try await delete("/documents/\(id)")
    }

    func documentStatus(_ id: String) async throws -> DocumentStatus {
        try await get("/documents/\(id)/status")
    }

    func reindexDocument(_ id: String) async throws {
        try await post("/documents/\(id)/reindex", body: EmptyBody())
    }

    func uploadDocument(fileURL: URL) async throws -> UploadResponse {
        do {
            var request = try makeRequest(path: "/documents/upload")
            request.httpMethod = "POST"

            let boundary = UUID().uuidString
            request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
            request.httpBody = try multipartBody(fileURL: fileURL, boundary: boundary)

            let (data, response) = try await session.data(for: request)
            try validate(response)
            return try decoder.decode(UploadResponse.self, from: data)
        } catch {
            await report(error)
            throw error
        }
    }

    // MARK: - Models

    func listModels() async throws -> [ModelInfo] {
        try await get("/models")
    }

    func loadModel(_ modelId: String) async throws {
        try await post("/models/load", body: ModelRequest(modelId: modelId))
    }

    func unloadModel() async throws {
        try await post("/models/unload", body: EmptyBody())
    }

    func downloadModel(_ modelId: String) async throws {
        try await post("/models/download", body: ModelRequest(modelId: modelId))
    }

    func modelDownloadEvents() -> AsyncStream<ModelDownloadEvent> {
        AsyncStream { continuation in
            Task {
                do {
                    var request = try makeRequest(path: "/models/download/progress")
                    request.setValue("text/event-stream", forHTTPHeaderField: "Accept")

                    let (bytes, _) = try await session.bytes(for: request)
                    var eventType: String?
                    var dataBuffer: String?

                    for try await line in bytes.lines {
                        if line.hasPrefix("event:") {
                            eventType = line.dropFirst(6).trimmingCharacters(in: .whitespaces)
                        } else if line.hasPrefix("data:") {
                            dataBuffer = line.dropFirst(5).trimmingCharacters(in: .whitespaces)
                            if dispatchModelDownloadEvent(
                                eventType: &eventType,
                                dataBuffer: &dataBuffer,
                                continuation: continuation
                            ) {
                                return
                            }
                        } else if line.isEmpty {
                            if dispatchModelDownloadEvent(
                                eventType: &eventType,
                                dataBuffer: &dataBuffer,
                                continuation: continuation
                            ) {
                                return
                            }
                        }
                    }
                } catch {
                    await report(error)
                    continuation.yield(.error(error.localizedDescription))
                }

                continuation.finish()
            }
        }
    }

    // MARK: - Settings

    func resetIndex() async throws {
        try await post("/settings/reset-index", body: EmptyBody())
    }

    func makeRequest(path: String) throws -> URLRequest {
        guard let url = URL(string: "\(baseURL)\(path)") else {
            throw APIClientError.invalidURL
        }

        return URLRequest(url: url)
    }

    // MARK: - Generic Helpers

    private func get<T: Decodable>(_ path: String) async throws -> T {
        do {
            let request = try makeRequest(path: path)
            let (data, response) = try await session.data(for: request)
            try validate(response)
            return try decoder.decode(T.self, from: data)
        } catch {
            await report(error)
            throw error
        }
    }

    private func post<B: Encodable, T: Decodable>(_ path: String, body: B) async throws -> T {
        do {
            var request = try makeRequest(path: path)
            request.httpMethod = "POST"
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = try encoder.encode(body)

            let (data, response) = try await session.data(for: request)
            try validate(response)
            return try decoder.decode(T.self, from: data)
        } catch {
            await report(error)
            throw error
        }
    }

    private func post<B: Encodable>(_ path: String, body: B) async throws {
        do {
            var request = try makeRequest(path: path)
            request.httpMethod = "POST"
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = try encoder.encode(body)

            let (_, response) = try await session.data(for: request)
            try validate(response)
        } catch {
            await report(error)
            throw error
        }
    }

    private func put<B: Encodable>(_ path: String, body: B) async throws {
        do {
            var request = try makeRequest(path: path)
            request.httpMethod = "PUT"
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = try encoder.encode(body)

            let (_, response) = try await session.data(for: request)
            try validate(response)
        } catch {
            await report(error)
            throw error
        }
    }

    private func delete(_ path: String) async throws {
        do {
            var request = try makeRequest(path: path)
            request.httpMethod = "DELETE"

            let (_, response) = try await session.data(for: request)
            try validate(response)
        } catch {
            await report(error)
            throw error
        }
    }

    private func multipartBody(fileURL: URL, boundary: String) throws -> Data {
        var body = Data()
        let fileData = try Data(contentsOf: fileURL)

        body.append(Data("--\(boundary)\r\n".utf8))
        body.append(Data("Content-Disposition: form-data; name=\"file\"; filename=\"\(fileURL.lastPathComponent)\"\r\n".utf8))
        body.append(Data("Content-Type: application/octet-stream\r\n\r\n".utf8))
        body.append(fileData)
        body.append(Data("\r\n--\(boundary)--\r\n".utf8))

        return body
    }

    private func validate(_ response: URLResponse) throws {
        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIClientError.invalidResponse
        }

        guard 200..<300 ~= httpResponse.statusCode else {
            throw APIClientError.httpStatus(httpResponse.statusCode)
        }
    }

    private func report(_ error: Error) async {
        await MainActor.run {
            ToastManager.shared.show("Error: \(error.localizedDescription)", style: .error)
        }
    }

    @discardableResult
    private func dispatchModelDownloadEvent(
        eventType: inout String?,
        dataBuffer: inout String?,
        continuation: AsyncStream<ModelDownloadEvent>.Continuation
    ) -> Bool {
        guard let type = eventType, let data = dataBuffer else {
            return false
        }

        defer {
            eventType = nil
            dataBuffer = nil
        }

        guard let event = parseModelDownloadEvent(type: type, data: data) else {
            return false
        }

        continuation.yield(event)

        switch event {
        case .done, .error:
            continuation.finish()
            return true
        case .progress:
            return false
        }
    }

    private func parseModelDownloadEvent(type: String, data: String) -> ModelDownloadEvent? {
        guard let jsonData = data.data(using: .utf8) else {
            return nil
        }

        switch type {
        case "progress":
            guard let payload = try? decoder.decode(ModelDownloadProgressPayload.self, from: jsonData) else {
                return nil
            }

            return .progress(
                modelId: payload.modelId,
                progress: payload.progress,
                downloadedGb: payload.downloadedGb,
                totalGb: payload.totalGb
            )
        case "done":
            guard let payload = try? decoder.decode(ModelDownloadDonePayload.self, from: jsonData) else {
                return nil
            }

            return .done(modelId: payload.modelId)
        case "error":
            guard let payload = try? decoder.decode(ModelDownloadErrorPayload.self, from: jsonData) else {
                return nil
            }

            return .error(payload.message)
        default:
            return nil
        }
    }
}

struct EmptyBody: Encodable {}

enum ModelDownloadEvent {
    case progress(modelId: String, progress: Double, downloadedGb: Double, totalGb: Double)
    case done(modelId: String)
    case error(String)
}

private struct ModelDownloadProgressPayload: Decodable {
    let modelId: String
    let progress: Double
    let downloadedGb: Double
    let totalGb: Double

    enum CodingKeys: String, CodingKey {
        case modelId = "model_id"
        case progress = "progress"
        case downloadedGb = "downloaded_gb"
        case totalGb = "total_gb"
    }
}

private struct ModelDownloadDonePayload: Decodable {
    let modelId: String

    enum CodingKeys: String, CodingKey {
        case modelId = "model_id"
    }
}

private struct ModelDownloadErrorPayload: Decodable {
    let message: String

    enum CodingKeys: String, CodingKey {
        case message = "message"
    }
}

private struct ModelRequest: Encodable {
    let modelId: String

    enum CodingKeys: String, CodingKey {
        case modelId = "model_id"
    }
}

enum APIClientError: LocalizedError {
    case invalidURL
    case invalidResponse
    case httpStatus(Int)

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Invalid API URL"
        case .invalidResponse:
            return "Invalid API response"
        case .httpStatus(let statusCode):
            return "Request failed with status \(statusCode)"
        }
    }
}

private enum APIClientDateFormatters {
    static let iso8601WithFractionalSeconds: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter
    }()

    static let iso8601: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        return formatter
    }()

    static let sqliteTimestamp: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
        return formatter
    }()
}
