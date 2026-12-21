import Foundation
import Testing
@testable import com_srmist_casewise

private struct FakeAIChatClient: AIChatClient {
    var completion: String
    func complete(system: String, user: String) async throws -> String { completion }
}

@MainActor
@Suite("Statute era classification")
struct StatuteEraTests {
    @Test("Classifies old-code and new-code statutes, leaving others unclassified",
          arguments: [
            ("Indian Penal Code, 1860, section 302", StatuteEra.preBNS),
            ("Code of Criminal Procedure, 1973, section 154", StatuteEra.preBNS),
            ("Indian Evidence Act, 1872, section 27", StatuteEra.preBNS),
            ("Bharatiya Nyaya Sanhita, 2023, section 103", StatuteEra.postBNS),
            ("Bharatiya Nagarik Suraksha Sanhita, 2023, section 173", StatuteEra.postBNS),
          ])
    func eraClassification(statute: String, expected: StatuteEra) {
        #expect(StatuteReference(statute).era == expected)
    }

    @Test("Statutes outside the transition, like the Constitution, have no era")
    func noEraOutsideTransition() {
        #expect(StatuteReference("Constitution of India, Articles 14 and 32").era == nil)
    }
}

@MainActor
@Suite("IPC-to-BNS question generation")
struct StatuteComparisonQuestionGeneratorTests {
    private static let validPayload = """
    [{"question": "Q?", "options": ["A", "B", "C", "D"], "correctAnswerIndex": 2, "explanation": "E", "hint": "H", "citation": "IPC s. 300"}]
    """

    private func caseWith(statutes: [String]) throws -> LegalCase {
        let base = try #require(try CaseRepository.loadCases().first { $0.id == "case001" })
        let record: [String: Any] = [
            "id": base.id, "title": base.title, "year": base.year, "topic": base.topic,
            "facts": base.facts, "legalIssue": base.legalIssue, "judgment": base.judgment,
            "legalPrinciple": base.legalPrinciple, "sourceURL": base.sourceURL,
            "relevantStatutes": statutes,
        ]
        return try JSONDecoder().decode(LegalCase.self, from: JSONSerialization.data(withJSONObject: record))
    }

    @Test("Generates a validated question when the case cites a transition-era statute")
    func generatesQuestion() async throws {
        let legalCase = try caseWith(statutes: ["Indian Penal Code, 1860, section 300"])
        let generator = AIStatuteComparisonQuestionGenerator(client: FakeAIChatClient(completion: Self.validPayload))
        let questions = try await generator.generateQuestions(for: legalCase, count: 1)
        #expect(questions.count == 1)
        #expect(questions[0].hint != nil && questions[0].citation != nil)
    }

    @Test("Refuses to generate when the case cites no IPC/BNS-transition statute")
    func refusesWithoutComparableStatute() async throws {
        let legalCase = try caseWith(statutes: ["Constitution of India, Article 21"])
        let generator = AIStatuteComparisonQuestionGenerator(client: FakeAIChatClient(completion: Self.validPayload))
        await #expect(throws: StatuteComparisonQuestionGeneratorError.noComparableStatutes) {
            try await generator.generateQuestions(for: legalCase, count: 1)
        }
    }

    @Test("Prompt names the old and new codes so the transition, not just one era, is tested")
    func promptNamesBothEras() throws {
        let statutes = [StatuteReference("Indian Penal Code, 1860, section 300")]
        let prompt = AIStatuteComparisonQuestionGenerator.userPrompt(for: try caseWith(statutes: ["Indian Penal Code, 1860, section 300"]), statutes: statutes, count: 1)
        #expect(prompt.contains("IPC / CrPC / Evidence Act era"))
    }
}
