import Foundation
import Testing
@testable import com_srmist_casewise

private struct FakeAIChatClient: AIChatClient {
    var completion: String
    func complete(system: String, user: String) async throws -> String { completion }
}

@MainActor
@Suite("AI case summary generation (IRAC/ISAC)")
struct CaseSummaryGeneratorTests {
    private func sampleCase() throws -> LegalCase {
        try #require(try CaseRepository.loadCases().first { $0.id == "case001" })
    }

    private static let validPayload = """
    {"issues": ["Was the provocation grave and sudden?"], "rule": "Exception 1 to s. 300 IPC.",
     "statute": "Indian Penal Code, 1860, section 300, Exception 1.",
     "application": "The court weighed the time between provocation and the act.",
     "conclusion": "The conviction was altered to culpable homicide not amounting to murder."}
    """

    @Test("Parses a well-formed completion into a complete IRAC/ISAC summary")
    func generatesSummary() async throws {
        let generator = AICaseSummaryGenerator(client: FakeAIChatClient(completion: Self.validPayload))
        let summary = try await generator.generateSummary(for: try sampleCase())
        #expect(summary.issues == ["Was the provocation grave and sudden?"])
        #expect(summary.rule.contains("Exception 1"))
        #expect(summary.conclusion.contains("culpable homicide"))
    }

    @Test("Strips markdown code fences before decoding")
    func stripsMarkdownFences() async throws {
        let generator = AICaseSummaryGenerator(client: FakeAIChatClient(completion: "```json\n\(Self.validPayload)\n```"))
        let summary = try await generator.generateSummary(for: try sampleCase())
        #expect(summary.rule.contains("Exception 1"))
    }

    @Test("Rejects malformed JSON instead of showing garbage to the student")
    func malformedOutput() async throws {
        let generator = AICaseSummaryGenerator(client: FakeAIChatClient(completion: "not json"))
        await #expect(throws: CaseSummaryGeneratorError.malformedOutput) {
            try await generator.generateSummary(for: try sampleCase())
        }
    }

    @Test("Rejects a summary that leaves a required field blank",
          arguments: ["issues", "rule", "statute", "application", "conclusion"])
    func incompleteOutput(blankField: String) async throws {
        var object: [String: Any] = [
            "issues": ["An issue."], "rule": "A rule.", "statute": "A statute.",
            "application": "An application.", "conclusion": "A conclusion.",
        ]
        object[blankField] = blankField == "issues" ? [] : "   "
        let json = String(data: try JSONSerialization.data(withJSONObject: object), encoding: .utf8)!
        let generator = AICaseSummaryGenerator(client: FakeAIChatClient(completion: json))
        await #expect(throws: CaseSummaryGeneratorError.incompleteOutput) {
            try await generator.generateSummary(for: try sampleCase())
        }
    }

    @Test("Grounds the prompt in the case's own facts, not outside knowledge")
    func promptIsGroundedInCase() throws {
        let legalCase = try sampleCase()
        let prompt = AICaseSummaryGenerator.userPrompt(for: legalCase)
        #expect(prompt.contains(legalCase.facts))
        #expect(prompt.contains(legalCase.legalPrinciple))
    }
}
