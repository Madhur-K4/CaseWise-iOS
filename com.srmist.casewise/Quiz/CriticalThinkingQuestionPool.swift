import Foundation

/// Narrows a question pool to what Critical Thinking is meant to test: the student's
/// accumulated learning history, not the whole bundled catalogue. Case-based practice
/// (`QuizSessionView` right after a case study) draws from one case; Critical Thinking
/// draws from everything studied so far, per the product spec's distinction between the two.
nonisolated enum CriticalThinkingQuestionPool {
    /// Questions whose case has been completed. Falls back to the full pool when nothing
    /// has been studied yet, so a new student isn't locked out of Critical Thinking entirely.
    static func studied(_ questions: [QuizQuestion], completedCaseIDs: Set<String>) -> [QuizQuestion] {
        guard !completedCaseIDs.isEmpty else { return questions }
        let filtered = questions.filter { completedCaseIDs.contains($0.caseID) }
        return filtered.isEmpty ? questions : filtered
    }
}
