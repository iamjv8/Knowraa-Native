import Foundation

struct SSEClient {
    func stream(request: ChatRequest) -> AsyncStream<SSEEvent> {
        AsyncStream { continuation in
            Task {
                do {
                    var urlRequest = try APIClient.shared.makeRequest(path: "/chat/stream")
                    urlRequest.httpMethod = "POST"
                    urlRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")
                    urlRequest.setValue("text/event-stream", forHTTPHeaderField: "Accept")
                    urlRequest.httpBody = try JSONEncoder().encode(request)

                    let (bytes, _) = try await URLSession.shared.bytes(for: urlRequest)
                    var eventType: String?
                    var dataBuffer: String?

                    for try await line in bytes.lines {
                        if line.hasPrefix("event:") {
                            eventType = line.dropFirst(6).trimmingCharacters(in: .whitespaces)
                        } else if line.hasPrefix("data:") {
                            dataBuffer = line.dropFirst(5).trimmingCharacters(in: .whitespaces)

                            if dispatchEvent(
                                eventType: &eventType,
                                dataBuffer: &dataBuffer,
                                continuation: continuation
                            ) {
                                return
                            }
                        } else if line.isEmpty {
                            if dispatchEvent(
                                eventType: &eventType,
                                dataBuffer: &dataBuffer,
                                continuation: continuation
                            ) {
                                return
                            }
                        }
                    }
                } catch {
                    continuation.yield(.error(error.localizedDescription))
                }

                continuation.finish()
            }
        }
    }

    @discardableResult
    private func dispatchEvent(
        eventType: inout String?,
        dataBuffer: inout String?,
        continuation: AsyncStream<SSEEvent>.Continuation
    ) -> Bool {
        guard let type = eventType, let data = dataBuffer else {
            return false
        }

        defer {
            eventType = nil
            dataBuffer = nil
        }

        guard let event = parseSSEEvent(type: type, data: data) else {
            return false
        }

        continuation.yield(event)

        switch event {
        case .done, .error:
            continuation.finish()
            return true
        case .token, .sources:
            return false
        }
    }

    private func parseSSEEvent(type: String, data: String) -> SSEEvent? {
        guard let jsonData = data.data(using: .utf8) else {
            return nil
        }

        let decoder = JSONDecoder()

        switch type {
        case "token":
            guard let payload = try? decoder.decode(TokenPayload.self, from: jsonData) else {
                return nil
            }

            return .token(payload.token)
        case "sources":
            guard let payload = try? decoder.decode(SourcesPayload.self, from: jsonData) else {
                return nil
            }

            return .sources(payload.sources)
        case "done":
            guard let payload = try? decoder.decode(DonePayload.self, from: jsonData) else {
                return nil
            }

            return .done(conversationId: payload.conversationId, totalTokens: payload.totalTokens)
        case "error":
            guard let payload = try? decoder.decode(ErrorPayload.self, from: jsonData) else {
                return nil
            }

            return .error(payload.message)
        default:
            return nil
        }
    }
}

private struct TokenPayload: Decodable {
    let token: String

    enum CodingKeys: String, CodingKey {
        case token = "token"
    }
}

private struct SourcesPayload: Decodable {
    let sources: [Source]

    enum CodingKeys: String, CodingKey {
        case sources = "sources"
    }
}

private struct DonePayload: Decodable {
    let conversationId: String
    let totalTokens: Int

    enum CodingKeys: String, CodingKey {
        case conversationId = "conversation_id"
        case totalTokens = "total_tokens"
    }
}

private struct ErrorPayload: Decodable {
    let message: String

    enum CodingKeys: String, CodingKey {
        case message = "message"
    }
}
