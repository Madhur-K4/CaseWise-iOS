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
}
