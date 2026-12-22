import Foundation
import Observation

/// Owns every case's AI-generated practice quiz, on-device.
///
/// A case's quiz is generated once, the first time it's needed, then persisted — so retaking a
/// quiz re-answers the same saved questions instead of a different set each time, and a single
/// successful generation survives even if the AI endpoint later becomes unreachable. There is no
/// bundled fallback: if generation fails, the case simply has no quiz yet.
@MainActor
@Observable
final class GeneratedQuizStore {
    private(set) var questionsByCaseID: [String: [QuizQuestion]] = [:]
    /// Set when previously generated questions exist on disk but couldn't be read.
    private(set) var loadError: String?
    private(set) var generatingCaseIDs: Set<String> = []

    @ObservationIgnored private let storage: GeneratedQuizFileStorage
    @ObservationIgnored private let generator: any CaseQuestionGenerating

    init(directory: URL? = nil, generator: any CaseQuestionGenerating = AICaseQuestionGenerator()) {
        self.storage = GeneratedQuizFileStorage(directory: directory ?? GeneratedQuizFileStorage.defaultDirectory)
        self.generator = generator
        do {
            questionsByCaseID = try storage.load()
        } catch {
            loadError = "Your saved practice questions couldn't be read."
        }
    }

    /// Every generated question across every case, for pooling (Critical Thinking, syllabus
    /// practice links, question-count badges). Only cases visited before show up here.
    var allQuestions: [QuizQuestion] { Array(questionsByCaseID.values.joined()) }

    func questions(for caseID: String) -> [QuizQuestion] { questionsByCaseID[caseID] ?? [] }

    func isGenerating(_ caseID: String) -> Bool { generatingCaseIDs.contains(caseID) }

    /// This case's saved questions, generating and persisting them first if none exist yet.
    @discardableResult
    func ensureQuestions(for legalCase: LegalCase, count: Int = 5) async throws -> [QuizQuestion] {
        if let existing = questionsByCaseID[legalCase.id], !existing.isEmpty { return existing }
        return try await generate(count, for: legalCase) { $0 }
    }

    /// Generates more questions and appends them to whatever this case already has saved.
    @discardableResult
    func generateMore(for legalCase: LegalCase, count: Int = 4) async throws -> [QuizQuestion] {
        try await generate(count, for: legalCase) { self.questionsByCaseID[legalCase.id, default: []] + $0 }
    }

    private func generate(_ count: Int, for legalCase: LegalCase,
                          combine: ([QuizQuestion]) -> [QuizQuestion]) async throws -> [QuizQuestion] {
        generatingCaseIDs.insert(legalCase.id)
        defer { generatingCaseIDs.remove(legalCase.id) }
        let generated = try await generator.generateQuestions(for: legalCase, count: count)
        let combined = combine(generated)
        questionsByCaseID[legalCase.id] = combined
        do {
            try storage.save(questionsByCaseID)
        } catch {
            loadError = "Generated practice questions couldn't be saved to this device."
        }
        return combined
    }
}

/// File-system access for generated quizzes, kept off the main actor.
nonisolated struct GeneratedQuizFileStorage: Sendable {
    let directory: URL

    static var defaultDirectory: URL {
        URL.applicationSupportDirectory.appending(path: "GeneratedQuizzes", directoryHint: .isDirectory)
    }

    private var fileURL: URL { directory.appending(path: "quizzes.json") }

    func load() throws -> [String: [QuizQuestion]] {
        guard FileManager.default.fileExists(atPath: fileURL.path(percentEncoded: false)) else { return [:] }
        return try JSONDecoder().decode([String: [QuizQuestion]].self, from: Data(contentsOf: fileURL))
    }

    /// Small enough to write synchronously, which keeps rapid generations in order.
    func save(_ questionsByCaseID: [String: [QuizQuestion]]) throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try JSONEncoder().encode(questionsByCaseID).write(to: fileURL, options: [.atomic, .completeFileProtectionUnlessOpen])
    }
}
