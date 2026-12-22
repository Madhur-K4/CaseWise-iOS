import Foundation
import Testing
@testable import com_srmist_casewise

private struct FakeQuestionGenerator: CaseQuestionGenerating {
    private let box: Box

    init() { box = Box() }

    func generateQuestions(for legalCase: LegalCase, count: Int) async throws -> [QuizQuestion] {
        box.callCount += 1
        return (0..<count).map { index in
            QuizQuestion(id: "\(legalCase.id)-gen-\(box.callCount)-\(index)", caseID: legalCase.id,
                         question: "Q\(index)?", options: ["A", "B"], correctAnswerIndex: 0,
                         explanation: "E", topicID: nil, topic: nil, difficulty: nil,
                         hint: "H", citation: "C")
        }
    }

    var generationCount: Int { box.callCount }

    private final class Box: @unchecked Sendable { var callCount = 0 }
}

private struct FailingGenerator: CaseQuestionGenerating {
    func generateQuestions(for legalCase: LegalCase, count: Int) async throws -> [QuizQuestion] {
        throw CaseQuestionGeneratorError.malformedOutput
    }
}

@MainActor
@Suite("Generated quiz store")
struct GeneratedQuizStoreTests {
    private func sampleCase() throws -> LegalCase {
        try #require(try CaseRepository.loadCases().first { $0.id == "case001" })
    }

    private func isolatedDirectory() -> URL {
        URL.temporaryDirectory.appending(path: "casewise.quizstore.tests.\(UUID().uuidString)", directoryHint: .isDirectory)
    }

    @Test("Generates once, then reuses the saved questions on later visits")
    func generatesOnce() async throws {
        let generator = FakeQuestionGenerator()
        let store = GeneratedQuizStore(directory: isolatedDirectory(), generator: generator)
        let legalCase = try sampleCase()

        let first = try await store.ensureQuestions(for: legalCase, count: 3)
        let second = try await store.ensureQuestions(for: legalCase, count: 3)
        #expect(first.map(\.id) == second.map(\.id))
        #expect(generator.generationCount == 1)
    }

    @Test("Generating more appends to, not replaces, the saved set")
    func generateMoreAppends() async throws {
        let generator = FakeQuestionGenerator()
        let store = GeneratedQuizStore(directory: isolatedDirectory(), generator: generator)
        let legalCase = try sampleCase()

        try await store.ensureQuestions(for: legalCase, count: 2)
        let appended = try await store.generateMore(for: legalCase, count: 2)
        #expect(appended.count == 4)
        #expect(store.questions(for: legalCase.id).count == 4)
    }

    @Test("Persists to disk and reloads across store instances")
    func persistsAcrossInstances() async throws {
        let directory = isolatedDirectory()
        let legalCase = try sampleCase()
        let first = GeneratedQuizStore(directory: directory, generator: FakeQuestionGenerator())
        let generated = try await first.ensureQuestions(for: legalCase, count: 3)

        let reloaded = GeneratedQuizStore(directory: directory, generator: FakeQuestionGenerator())
        #expect(reloaded.loadError == nil)
        #expect(reloaded.questions(for: legalCase.id).map(\.id) == generated.map(\.id))
    }

    @Test("Propagates generation failure and saves nothing")
    func propagatesFailure() async throws {
        let store = GeneratedQuizStore(directory: isolatedDirectory(), generator: FailingGenerator())
        let legalCase = try sampleCase()
        await #expect(throws: CaseQuestionGeneratorError.malformedOutput) {
            try await store.ensureQuestions(for: legalCase)
        }
        #expect(store.questions(for: legalCase.id).isEmpty)
    }

    @Test("Pools every case's generated questions for Critical Thinking / syllabus practice")
    func poolsAcrossCases() async throws {
        let cases = try CaseRepository.loadCases()
        let first = try #require(cases.first)
        let second = try #require(cases.dropFirst().first)
        let store = GeneratedQuizStore(directory: isolatedDirectory(), generator: FakeQuestionGenerator())
        try await store.ensureQuestions(for: first, count: 2)
        try await store.ensureQuestions(for: second, count: 2)
        #expect(store.allQuestions.count == 4)
        #expect(Set(store.allQuestions.map(\.caseID)) == [first.id, second.id])
    }
}
