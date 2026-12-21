import Foundation

nonisolated struct QuizQuestion: Codable, Identifiable, Hashable, Sendable {
    let id: String
    let caseID: String
    let question: String
    let options: [String]
    let correctAnswerIndex: Int
    let explanation: String
    let topicID: String?
    let topic: String?
    let difficulty: String?
    /// A nudge towards the right approach, shown before the student answers.
    /// Absent on most bundled questions; AI-generated questions always set it.
    let hint: String?
    /// Reference into the source judgment supporting the correct answer, e.g. a
    /// paragraph or holding. Absent on most bundled questions; AI-generated
    /// questions always set it, since every generated citation must be checkable
    /// against the judgment it names.
    let citation: String?
}
