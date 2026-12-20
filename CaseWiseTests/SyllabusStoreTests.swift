import Foundation
import Testing
@testable import com_srmist_casewise

@MainActor
@Suite("Syllabus persistence and navigation state")
struct SyllabusStoreTests {
    private let defaults: UserDefaults
    private let directory: URL

    init() throws {
        let suite = "casewise.tests.\(UUID().uuidString)"
        defaults = try #require(UserDefaults(suiteName: suite))
        directory = URL.temporaryDirectory.appending(path: suite, directoryHint: .isDirectory)
    }

    @Test("First-time users without a syllabus need onboarding")
    func firstLaunch() {
        let store = SyllabusStore(defaults: defaults, directory: directory)
        #expect(store.needsOnboarding)
        #expect(store.syllabus == nil)
        #expect(store.loadError == nil)
    }

    @Test("Saving persists the syllabus and original, and returning users skip onboarding")
    func saveAndRelaunch() async throws {
        let original = Data("%PDF-original".utf8)
        let store = SyllabusStore(defaults: defaults, directory: directory)
        try await store.save(.sample(), original: .sample(bytes: original))

        #expect(!store.needsOnboarding)
        let url = try #require(store.originalDocumentURL)
        #expect(try Data(contentsOf: url) == original)

        // Simulate the next launch.
        let relaunched = SyllabusStore(defaults: defaults, directory: directory)
        #expect(!relaunched.needsOnboarding)
        #expect(relaunched.syllabus == store.syllabus)
        #expect(relaunched.syllabus?.subjects.first?.title == "Criminal Justice")
        #expect(defaults.bool(forKey: SyllabusStore.onboardingCompletedKey))
    }

    @Test("Replacing the syllabus keeps learning progress and removes the old original")
    func replacementPreservesProgress() async throws {
        let progress = ProgressStore(defaults: defaults)
        progress.toggleBookmark(for: "case-1")
        progress.markCaseCompleted("case-2")
        progress.recordQuizAttempt(quizID: "quiz-1", correctAnswers: 3, totalQuestions: 4)

        let store = SyllabusStore(defaults: defaults, directory: directory)
        try await store.save(.sample(fileName: "first.pdf"), original: .sample(bytes: Data("first".utf8)))
        let firstURL = try #require(store.originalDocumentURL)

        try await store.save(.sample(fileName: "second.pdf", university: "Another University"),
                             original: .sample(bytes: Data("second".utf8)))
        let secondURL = try #require(store.originalDocumentURL)

        #expect(!FileManager.default.fileExists(atPath: firstURL.path(percentEncoded: false)))
        #expect(try Data(contentsOf: secondURL) == Data("second".utf8))
        #expect(store.syllabus?.university == "Another University")

        let reloadedProgress = ProgressStore(defaults: defaults)
        #expect(reloadedProgress.isBookmarked("case-1"))
        #expect(reloadedProgress.isCompleted("case-2"))
        #expect(reloadedProgress.quizAttempts.count == 1)
    }

    @Test("Resetting progress does not remove the syllabus")
    func resetProgressKeepsSyllabus() async throws {
        let store = SyllabusStore(defaults: defaults, directory: directory)
        try await store.save(.sample(), original: .sample())

        ProgressStore(defaults: defaults).resetAllProgress()

        let relaunched = SyllabusStore(defaults: defaults, directory: directory)
        #expect(relaunched.syllabus != nil)
        #expect(!relaunched.needsOnboarding)
    }

    @Test("A damaged saved syllabus is reported without crashing")
    func corruptFile() throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try Data("{not json".utf8).write(to: directory.appending(path: "syllabus.json"))
        let store = SyllabusStore(defaults: defaults, directory: directory)
        #expect(store.syllabus == nil)
        #expect(store.loadError != nil)
    }

    @Test("Syllabus round-trips through Codable unchanged")
    func codableRoundTrip() throws {
        let syllabus = Syllabus.sample()
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let decoded = try decoder.decode(Syllabus.self, from: encoder.encode(syllabus))
        #expect(decoded.semesters == syllabus.semesters)
        #expect(decoded.university == syllabus.university)
        #expect(decoded.schemaVersion == Syllabus.currentSchemaVersion)
    }
}
