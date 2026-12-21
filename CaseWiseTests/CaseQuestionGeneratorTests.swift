import Foundation
import Testing
@testable import com_srmist_casewise

private struct FakeAIChatClient: AIChatClient {
    var completion: String

    func complete(system: String, user: String) async throws -> String { completion }
}

private struct FailingClient: AIChatClient {
    func complete(system: String, user: String) async throws -> String { throw AIChatError.endpointNotConfigured }
}

@MainActor
@Suite("Per-case AI question generation")
struct CaseQuestionGeneratorTests {
    private func sampleCase() throws -> LegalCase {
        try #require(try CaseRepository.loadCases().first { $0.id == "case001" })
    }

    private static let validPayload = """
    [
      {"question": "Q1?", "options": ["A", "B", "C", "D"], "correctAnswerIndex": 1, "explanation": "E1", "hint": "H1", "citation": "C1"},
      {"question": "Q2?", "options": ["A", "B", "C", "D"], "correctAnswerIndex": 0, "explanation": "E2", "hint": "H2", "citation": "C2"}
    ]
    """

    @Test("Parses a well-formed completion into validated questions with hint and citation")
    func generatesQuestions() async throws {
        let legalCase = try sampleCase()
        let generator = AICaseQuestionGenerator(client: FakeAIChatClient(completion: Self.validPayload))
        let questions = try await generator.generateQuestions(for: legalCase, count: 2)
        #expect(questions.count == 2)
        #expect(questions.allSatisfy { $0.caseID == legalCase.id })
        #expect(questions.allSatisfy { $0.hint != nil && $0.citation != nil })
        #expect(Set(questions.map(\.id)).count == 2) // unique generated IDs
    }

    @Test("Strips markdown code fences before decoding")
    func stripsMarkdownFences() async throws {
        let legalCase = try sampleCase()
        let fenced = "```json\n\(Self.validPayload)\n```"
        let generator = AICaseQuestionGenerator(client: FakeAIChatClient(completion: fenced))
        let questions = try await generator.generateQuestions(for: legalCase, count: 2)
        #expect(questions.count == 2)
    }

    @Test("Rejects malformed JSON instead of showing garbage to the student")
    func malformedOutput() async throws {
        let legalCase = try sampleCase()
        let generator = AICaseQuestionGenerator(client: FakeAIChatClient(completion: "not json"))
        await #expect(throws: CaseQuestionGeneratorError.malformedOutput) {
            try await generator.generateQuestions(for: legalCase, count: 2)
        }
    }

    @Test("Rejects a completion with the wrong number of questions")
    func countMismatch() async throws {
        let legalCase = try sampleCase()
        let generator = AICaseQuestionGenerator(client: FakeAIChatClient(completion: Self.validPayload))
        await #expect(throws: CaseQuestionGeneratorError.countMismatch) {
            try await generator.generateQuestions(for: legalCase, count: 5)
        }
    }

    @Test("Rejects a completion with an out-of-range answer index")
    func invalidAnswerIndex() async throws {
        let legalCase = try sampleCase()
        let bad = #"[{"question": "Q?", "options": ["A", "B"], "correctAnswerIndex": 9, "explanation": "E", "hint": "H", "citation": "C"}]"#
        let generator = AICaseQuestionGenerator(client: FakeAIChatClient(completion: bad))
        await #expect(throws: RepositoryError.self) {
            try await generator.generateQuestions(for: legalCase, count: 1)
        }
    }

    @Test("Propagates the underlying client error instead of swallowing it")
    func propagatesClientError() async throws {
        let legalCase = try sampleCase()
        let generator = AICaseQuestionGenerator(client: FailingClient())
        await #expect(throws: AIChatError.endpointNotConfigured) {
            try await generator.generateQuestions(for: legalCase, count: 2)
        }
    }

    @Test("Grounds the prompt in the case's own facts, not generic trivia")
    func promptIsGroundedInCase() throws {
        let legalCase = try sampleCase()
        let prompt = AICaseQuestionGenerator.userPrompt(for: legalCase, count: 3)
        #expect(prompt.contains(legalCase.facts))
        #expect(prompt.contains(legalCase.legalIssue))
        #expect(prompt.contains("exactly 3 MCQs"))
    }
}
