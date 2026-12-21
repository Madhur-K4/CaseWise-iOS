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

    @Test("Decodes the first choice's content on success")
    func successfulCompletion() async throws {
        StubURLProtocol.handler = { request in
            #expect(request.url?.absoluteString == "http://localhost:8000/v1/chat/completions")
            let json = #"{"choices":[{"message":{"content":"the answer"}}]}"#
            return (Data(json.utf8), 200)
        }
        let client = OpenAICompatibleChatClient(baseURL: "http://localhost:8000/v1", session: stubbedSession())
        let result = try await client.complete(system: "sys", user: "hello")
        #expect(result == "the answer")
    }

    @Test("Surfaces an empty-completion error instead of returning blank text")
    func emptyCompletion() async throws {
        StubURLProtocol.handler = { _ in (Data(#"{"choices":[{"message":{"content":""}}]}"#.utf8), 200) }
        let client = OpenAICompatibleChatClient(baseURL: "http://localhost:8000/v1", session: stubbedSession())
        await #expect(throws: AIChatError.emptyCompletion) {
            try await client.complete(system: "sys", user: "hello")
        }
    }

    @Test("Surfaces an invalid-response error instead of crashing on malformed JSON")
    func malformedResponse() async throws {
        StubURLProtocol.handler = { _ in (Data("not json".utf8), 200) }
        let client = OpenAICompatibleChatClient(baseURL: "http://localhost:8000/v1", session: stubbedSession())
        await #expect(throws: AIChatError.invalidResponse) {
            try await client.complete(system: "sys", user: "hello")
        }
    }
}
