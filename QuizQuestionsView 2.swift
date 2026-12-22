import SwiftUI

/// Loads AI-generated questions already saved by `GeneratedQuizStore` (all, or the given IDs in
/// order) and runs them as one quiz. Answers are reviewed at the end; see `QuizSessionView`.
struct QuizQuestionsView: View {
    @Environment(GeneratedQuizStore.self) private var quizStore
    @State private var questions: [QuizQuestion] = []
    @State private var casesByID: [String: LegalCase] = [:]
    @State private var errorMessage: String?
    @State private var isLoaded = false

    private let requestedQuestionIDs: [String]?
    private let title: String?

    init(questionIDs: [String]? = nil, title: String? = nil) {
        requestedQuestionIDs = questionIDs
        self.title = title
    }

    private var quizID: String {
        let caseIDs = Set(questions.map(\.caseID))
        if requestedQuestionIDs == nil { return "criminal-law-bundled-quiz" }
        if caseIDs.count == 1, let caseID = caseIDs.first { return "case-\(caseID)" }
        return "criminal-law-topic-quiz"
    }

    private var resolvedTitle: String {
        if let title { return title }
        let caseIDs = Set(questions.map(\.caseID))
        if caseIDs.count == 1, let caseID = caseIDs.first, let legalCase = casesByID[caseID] { return legalCase.title }
        return "Criminal Law Quiz"
    }

    var body: some View {
        Group {
            if let errorMessage {
                ZStack {
                    QuizPalette.background.ignoresSafeArea()
                    ContentUnavailableView("Unable to Load Quiz", systemImage: "exclamationmark.triangle", description: Text(errorMessage))
                }
            } else if !isLoaded {
                ZStack {
                    QuizPalette.background.ignoresSafeArea()
                    ProgressView("Loading quiz…")
                }
            } else {
                QuizSessionView(title: resolvedTitle, questions: questions, quizID: quizID, casesByID: casesByID)
            }
        }
        .task { loadQuiz() }
    }

    private func loadQuiz() {
        guard !isLoaded else { return }
        do {
            let allQuestions = quizStore.allQuestions
            if let ids = requestedQuestionIDs {
                let byID = Dictionary(uniqueKeysWithValues: allQuestions.map { ($0.id, $0) })
                questions = ids.compactMap { byID[$0] }
            } else {
                questions = allQuestions
            }
            casesByID = Dictionary(uniqueKeysWithValues: try CaseRepository.loadCases().map { ($0.id, $0) })
            if questions.isEmpty { errorMessage = "There are no generated questions for this selection yet." }
            isLoaded = true
        } catch { errorMessage = error.localizedDescription }
    }
}

#Preview {
    NavigationStack {
        QuizQuestionsView()
            .environmentObject(ProgressStore())
            .environment(GeneratedQuizStore())
    }
}
