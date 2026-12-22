import Foundation

/// A minimal JSON Schema representation — just expressive enough for this app's generator
/// payloads — used to ask an OpenAI-compatible server for schema-constrained ("structured
/// outputs") completions instead of relying on prompt wording alone. Verified against a live
/// vLLM server: plain prompt instructions ("respond as JSON") are not reliably followed by small
/// models, but `response_format: json_schema` constrains decoding so the server literally can't
/// emit a token that would break the schema.
nonisolated indirect enum AIJSONSchema: Sendable {
    case string
    case integer
    case array(items: AIJSONSchema, minItems: Int? = nil, maxItems: Int? = nil)
    case object(properties: [(String, AIJSONSchema)], required: [String])

    /// A `JSONSerialization`-compatible representation. Built and consumed synchronously within
    /// one request, so the `Any` here never crosses an actor boundary.
    var jsonValue: Any {
        switch self {
        case .string:
            return ["type": "string"]
        case .integer:
            return ["type": "integer"]
        case .array(let items, let minItems, let maxItems):
            var value: [String: Any] = ["type": "array", "items": items.jsonValue]
            if let minItems { value["minItems"] = minItems }
            if let maxItems { value["maxItems"] = maxItems }
            return value
        case .object(let properties, let required):
            var propertiesValue: [String: Any] = [:]
            for (name, schema) in properties { propertiesValue[name] = schema.jsonValue }
            return [
                "type": "object",
                "properties": propertiesValue,
                "required": required,
                "additionalProperties": false,
            ] as [String: Any]
        }
    }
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
    /// Like `complete`, but asks the server to constrain its output to `schema` when the server
    /// supports structured output (e.g. vLLM's `response_format: json_schema`). Conformers that
    /// don't implement this get the default below, which just falls back to plain `complete` —
    /// so existing fakes in tests don't need to change.
    func completeStructured(system: String, user: String, schemaName: String, schema: AIJSONSchema) async throws -> String
}

extension AIChatClient {
    func completeStructured(system: String, user: String, schemaName: String, schema: AIJSONSchema) async throws -> String {
        try await complete(system: system, user: user)
    }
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
        try await send(system: system, user: user, responseFormat: nil)
    }

    func completeStructured(system: String, user: String, schemaName: String, schema: AIJSONSchema) async throws -> String {
        let responseFormat: [String: Any] = [
            "type": "json_schema",
            "json_schema": [
                "name": schemaName,
                "schema": schema.jsonValue,
                "strict": true,
            ] as [String: Any],
        ]
        return try await send(system: system, user: user, responseFormat: responseFormat)
    }

    private func send(system: String, user: String, responseFormat: [String: Any]?) async throws -> String {
        guard let baseURL, let url = Self.completionsURL(for: baseURL) else {
            throw AIChatError.endpointNotConfigured
        }
        let resolvedModel: String
        if let model {
            resolvedModel = model
        } else {
            resolvedModel = try await Self.discoverModel(baseURL: baseURL, session: session)
        }
        var body: [String: Any] = [
            "model": resolvedModel,
            "messages": [
                ["role": "system", "content": system],
                ["role": "user", "content": user],
            ],
        ]
        if let responseFormat { body["response_format"] = responseFormat }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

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
