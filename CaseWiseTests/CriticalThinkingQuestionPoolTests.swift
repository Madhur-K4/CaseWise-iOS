import Foundation
import Testing
@testable import com_srmist_casewise

@MainActor
@Suite("Critical Thinking question pool")
struct CriticalThinkingQuestionPoolTests {
    private func question(_ id: String, caseID: String) throws -> QuizQuestion {
        let record: [String: Any] = ["id": id, "caseID": caseID, "question": "Q?", "options": ["A", "B"], "correctAnswerIndex": 0, "explanation": "E"]
        return try JSONDecoder().decode(QuizQuestion.self, from: JSONSerialization.data(withJSONObject: record))
    }

    @Test("Narrows to questions from completed cases only")
    func narrowsToStudiedCases() throws {
        let questions = try [question("q1", caseID: "case001"), question("q2", caseID: "case002"), question("q3", caseID: "case003")]
        let result = CriticalThinkingQuestionPool.studied(questions, completedCaseIDs: ["case002"])
        #expect(result.map(\.id) == ["q2"])
    }

    @Test("Falls back to the full pool before anything has been studied")
    func fallsBackWhenNothingStudied() throws {
        let questions = try [question("q1", caseID: "case001"), question("q2", caseID: "case002")]
        let result = CriticalThinkingQuestionPool.studied(questions, completedCaseIDs: [])
        #expect(result.count == 2)
    }

    @Test("Falls back to the full pool if completed cases share no questions")
    func fallsBackWhenNoOverlap() throws {
        let questions = try [question("q1", caseID: "case001")]
        let result = CriticalThinkingQuestionPool.studied(questions, completedCaseIDs: ["case999"])
        #expect(result.map(\.id) == ["q1"])
    }
}
