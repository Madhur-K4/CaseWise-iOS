import Foundation
import Testing
@testable import com_srmist_casewise

/// Intercepts `URLSession` traffic so the real `OpenAICompatibleChatClient` can be
/// exercised end-to-end without a live server.
private final class StubURLProtocol: URLProtocol {
    nonisolated(unsafe) static var handler: (@Sendable (URLRequest) -> (Data, Int))?

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        let (data, status) = Self.handler?(request) ?? (Data(), 500)
        let response = HTTPURLResponse(url: request.url!, statusCode: status, httpVersion: nil, headerFields: nil)!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: data)
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}

private func stubbedSession() -> URLSession {
    let configuration = URLSessionConfiguration.ephemeral
    configuration.protocolClasses = [StubURLProtocol.self]
    return URLSession(configuration: configuration)
}

// Serialized: tests stub a shared `StubURLProtocol.handler`, which races under parallel execution.
@Suite("OpenAI-compatible chat client", .serialized)
struct AIChatClientTests {
    @Test("Builds the completions URL with or without a trailing slash")
    func completionsURLBuilding() {
        #expect(OpenAICompatibleChatClient.completionsURL(for: "http://localhost:8000/v1")?.absoluteString
                == "http://localhost:8000/v1/chat/completions")
        #expect(OpenAICompatibleChatClient.completionsURL(for: "http://localhost:8000/v1/")?.absoluteString
                == "http://localhost:8000/v1/chat/completions")
    }

    @Test("Throws instead of calling out when no endpoint is configured")
    func noEndpoint() async throws {
        let client = OpenAICompatibleChatClient(baseURL: nil, session: stubbedSession())
        await #expect(throws: AIChatError.endpointNotConfigured) {
            try await client.complete(system: "sys", user: "hello")
        }
    }

    @Test("Decodes the first choice's content on success, using a pinned model")
    func successfulCompletion() async throws {
        StubURLProtocol.handler = { request in
            #expect(request.url?.absoluteString == "http://localhost:8000/v1/chat/completions")
            let json = #"{"choices":[{"message":{"content":"the answer"}}]}"#
            return (Data(json.utf8), 200)
        }
        let client = OpenAICompatibleChatClient(baseURL: "http://localhost:8000/v1", model: "test-model", session: stubbedSession())
        let result = try await client.complete(system: "sys", user: "hello")
        #expect(result == "the answer")
    }

    @Test("Surfaces an empty-completion error instead of returning blank text")
    func emptyCompletion() async throws {
        StubURLProtocol.handler = { _ in (Data(#"{"choices":[{"message":{"content":""}}]}"#.utf8), 200) }
        let client = OpenAICompatibleChatClient(baseURL: "http://localhost:8000/v1", model: "test-model", session: stubbedSession())
        await #expect(throws: AIChatError.emptyCompletion) {
            try await client.complete(system: "sys", user: "hello")
        }
    }

    @Test("Surfaces an invalid-response error instead of crashing on malformed JSON")
    func malformedResponse() async throws {
        StubURLProtocol.handler = { _ in (Data("not json".utf8), 200) }
        let client = OpenAICompatibleChatClient(baseURL: "http://localhost:8000/v1", model: "test-model", session: stubbedSession())
        await #expect(throws: AIChatError.invalidResponse) {
            try await client.complete(system: "sys", user: "hello")
        }
    }

    @Test("Builds the models URL with or without a trailing slash")
    func modelsURLBuilding() {
        #expect(OpenAICompatibleChatClient.modelsURL(for: "http://localhost:8000/v1")?.absoluteString
                == "http://localhost:8000/v1/models")
        #expect(OpenAICompatibleChatClient.modelsURL(for: "http://localhost:8000/v1/")?.absoluteString
                == "http://localhost:8000/v1/models")
    }

    @Test("Asks the server what it's serving when no model is pinned, and uses that model in the request")
    func discoversModelWhenUnpinned() async throws {
        StubURLProtocol.handler = { request in
            if request.url?.path.hasSuffix("/models") == true {
                return (Data(#"{"data":[{"id":"GSMS-B/Indian-Legal-Llama-3.2-3B"}]}"#.utf8), 200)
            }
            let body = (try? JSONSerialization.jsonObject(with: request.httpBodyStreamData() ?? Data())) as? [String: Any]
            #expect(body?["model"] as? String == "GSMS-B/Indian-Legal-Llama-3.2-3B")
            return (Data(#"{"choices":[{"message":{"content":"the answer"}}]}"#.utf8), 200)
        }
        let client = OpenAICompatibleChatClient(baseURL: "http://localhost:8000/v1", model: nil, session: stubbedSession())
        let result = try await client.complete(system: "sys", user: "hello")
        #expect(result == "the answer")
    }

    @Test("Surfaces a clear error when the server serves no model at all")
    func noModelAvailable() async throws {
        StubURLProtocol.handler = { _ in (Data(#"{"data":[]}"#.utf8), 200) }
        let client = OpenAICompatibleChatClient(baseURL: "http://localhost:8000/v1", model: nil, session: stubbedSession())
        await #expect(throws: AIChatError.noModelAvailable) {
            try await client.complete(system: "sys", user: "hello")
        }
    }

    @Test("completeStructured sends a response_format schema, not just prompt wording")
    func structuredRequestIncludesSchema() async throws {
        StubURLProtocol.handler = { request in
            let body = (try? JSONSerialization.jsonObject(with: request.httpBodyStreamData() ?? Data())) as? [String: Any]
            let responseFormat = body?["response_format"] as? [String: Any]
            #expect(responseFormat?["type"] as? String == "json_schema")
            let jsonSchema = responseFormat?["json_schema"] as? [String: Any]
            #expect(jsonSchema?["name"] as? String == "test_schema")
            let schema = jsonSchema?["schema"] as? [String: Any]
            #expect(schema?["type"] as? String == "object")
            return (Data(#"{"choices":[{"message":{"content":"ok"}}]}"#.utf8), 200)
        }
        let client = OpenAICompatibleChatClient(baseURL: "http://localhost:8000/v1", model: "test-model", session: stubbedSession())
        let schema = AIJSONSchema.object(properties: [("field", .string)], required: ["field"])
        let result = try await client.completeStructured(system: "sys", user: "hello", schemaName: "test_schema", schema: schema)
        #expect(result == "ok")
    }

    @Test("A fake client without completeStructured falls back to plain complete")
    func defaultCompleteStructuredFallsBack() async throws {
        struct FakeClient: AIChatClient {
            func complete(system: String, user: String) async throws -> String { "fallback" }
        }
        let result = try await FakeClient().completeStructured(system: "sys", user: "hello", schemaName: "x", schema: .string)
        #expect(result == "fallback")
    }
}

private extension URLRequest {
    /// `httpBody` is nil once `URLSession` hands the request to a `URLProtocol`; read the
    /// stream instead so stubbed tests can still inspect what was sent.
    func httpBodyStreamData() -> Data? {
        guard let stream = httpBodyStream else { return nil }
        stream.open()
        defer { stream.close() }
        var data = Data()
        let bufferSize = 4096
        var buffer = [UInt8](repeating: 0, count: bufferSize)
        while stream.hasBytesAvailable {
            let read = stream.read(&buffer, maxLength: bufferSize)
            guard read > 0 else { break }
            data.append(buffer, count: read)
        }
        return data
    }
}
