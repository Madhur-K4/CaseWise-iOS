import Foundation

nonisolated struct AIChatMessage: Codable, Sendable {
    let role: String
    let content: String
}

private struct AIChatRequestBody: Encodable, Sendable {
    let model: String
    let messages: [AIChatMessage]
}

private struct AIChatResponseBody: Decodable, Sendable {
    struct Choice: Decodable, Sendable {
        struct Message: Decodable, Sendable { let content: String }
        let message: Message
    }
    let choices: [Choice]
}

private struct ModelsListResponse: Decodable, Sendable {
    struct ModelInfo: Decodable, Sendable { let id: String }
    let data: [ModelInfo]
}

nonisolated enum AIChatError: LocalizedError, Equatable {
    case endpointNotConfigured
    case invalidResponse
    case requestFailed(String)
    case emptyCompletion
    case noModelAvailable

    var errorDescription: String? {
        switch self {
        case .endpointNotConfigured: "No AI endpoint is configured."
        case .invalidResponse: "The AI endpoint returned an unexpected response."
        case .requestFailed(let message): "The AI request failed: \(message)"
        case .emptyCompletion: "The AI endpoint returned no completion."
        case .noModelAvailable: "The AI endpoint isn't serving any model."
        }
    }
}

/// Sends one-shot chat-completion requests to an OpenAI-compatible endpoint.
///
/// Every AI feature in this app (case summarisation, question generation, the daily
/// planner, critical thinking) is written against this protocol, never against a
/// concrete HTTP client, so tests can inject a fake and run without a live server.
nonisolated protocol AIChatClient: Sendable {
    func complete(system: String, user: String) async throws -> String
}

/// Talks to the endpoint resolved by `AIConfig.baseURL` using the standard
/// OpenAI `/chat/completions` request/response shape. No retry, auth or TLS handling
/// by design — see `AIConfig` for why.
nonisolated struct OpenAICompatibleChatClient: AIChatClient {
    var baseURL: String? = AIConfig.baseURL
    /// Which model to ask for. `nil` (the default) means "ask the server what it's serving" via
    /// `GET /models`, since the specific model name is as machine-specific as the port — never
    /// hardcode one here. Set this only to pin a specific model when a server serves several.
    var model: String? = AIConfig.modelOverride
    var session: URLSession = .shared

    func complete(system: String, user: String) async throws -> String {
        guard let baseURL, let url = Self.completionsURL(for: baseURL) else {
            throw AIChatError.endpointNotConfigured
        }
        let resolvedModel: String
        if let model {
            resolvedModel = model
        } else {
            resolvedModel = try await Self.discoverModel(baseURL: baseURL, session: session)
        }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(AIChatRequestBody(
            model: resolvedModel,
            messages: [AIChatMessage(role: "system", content: system), AIChatMessage(role: "user", content: user)]
        ))

        let data: Data
        do {
            (data, _) = try await session.data(for: request)
        } catch {
            throw AIChatError.requestFailed(error.localizedDescription)
        }
        guard let decoded = try? JSONDecoder().decode(AIChatResponseBody.self, from: data) else {
            throw AIChatError.invalidResponse
        }
        guard let content = decoded.choices.first?.message.content,
              !content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw AIChatError.emptyCompletion
        }
        return content
    }

    static func completionsURL(for baseURL: String) -> URL? {
        let trimmed = baseURL.hasSuffix("/") ? String(baseURL.dropLast()) : baseURL
        return URL(string: "\(trimmed)/chat/completions")
    }

    static func modelsURL(for baseURL: String) -> URL? {
        let trimmed = baseURL.hasSuffix("/") ? String(baseURL.dropLast()) : baseURL
        return URL(string: "\(trimmed)/models")
    }

    private static func discoverModel(baseURL: String, session: URLSession) async throws -> String {
        guard let url = modelsURL(for: baseURL) else { throw AIChatError.endpointNotConfigured }
        let data: Data
        do {
            (data, _) = try await session.data(from: url)
        } catch {
            throw AIChatError.requestFailed(error.localizedDescription)
        }
        guard let list = try? JSONDecoder().decode(ModelsListResponse.self, from: data),
              let first = list.data.first else {
            throw AIChatError.noModelAvailable
        }
        return first.id
    }
}
