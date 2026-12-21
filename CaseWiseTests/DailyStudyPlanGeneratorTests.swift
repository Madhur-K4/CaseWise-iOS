import Foundation
import Testing
@testable import com_srmist_casewise

@MainActor
@Suite("AI-powered daily study planner")
struct DailyStudyPlanGeneratorTests {
    private func cases() throws -> [LegalCase] { try CaseRepository.loadCases() }
    private func questions() throws -> [QuizQuestion] { try CaseRepository.loadQuizQuestions() }

    @Test("A fresh student gets a case, its summaries and its quiz, but no revision or assessment yet")
    func freshStudentPlan() throws {
        let plan = DailyStudyPlanGenerator.plan(cases: try cases(), questions: try questions(),
                                                 completedCaseIDs: [], quizAttempts: [])
        #expect(plan.tasks.contains { if case .readCase = $0.kind { true } else { false } })
        #expect(plan.tasks.contains { if case .readSummaries = $0.kind { true } else { false } })
        #expect(plan.tasks.contains { if case .casePractice = $0.kind { true } else { false } })
        #expect(!plan.tasks.contains { $0.kind == .criticalThinkingAssessment })
        #expect(!plan.tasks.contains { if case .reviseWeakSubject = $0.kind { true } else { false } })
    }

    @Test("Once something is completed, a critical thinking assessment closes the plan")
    func assessmentAppearsAfterProgress() throws {
        let allCases = try cases()
        let completed = try #require(allCases.first)
        let plan = DailyStudyPlanGenerator.plan(cases: allCases, questions: try questions(),
                                                 completedCaseIDs: [completed.id], quizAttempts: [])
        #expect(plan.tasks.last?.kind == .criticalThinkingAssessment)
    }

    @Test("The weakest-scoring subject is surfaced for revision, not the strongest")
    func revisesTheWeakestSubject() throws {
        let allCases = try cases()
        let penalCase = try #require(allCases.first { $0.primarySubject == .penalCode })
        let procedureCase = try #require(allCases.first { $0.primarySubject == .criminalProcedure })
        let attempts = [
            QuizAttempt(id: UUID(), quizID: "case-\(penalCase.id)", correctAnswers: 1, totalQuestions: 10, completedAt: .now),
            QuizAttempt(id: UUID(), quizID: "case-\(procedureCase.id)", correctAnswers: 9, totalQuestions: 10, completedAt: .now),
        ]
        let plan = DailyStudyPlanGenerator.plan(cases: allCases, questions: try questions(),
                                                 completedCaseIDs: [penalCase.id, procedureCase.id], quizAttempts: attempts)
        #expect(plan.tasks.contains { $0.kind == .reviseWeakSubject(.penalCode) })
        #expect(!plan.tasks.contains { $0.kind == .reviseWeakSubject(.criminalProcedure) })
    }

    @Test("Attempts on quizzes outside the case-based convention (e.g. Critical Thinking) don't skew subject scoring")
    func nonCaseAttemptsAreIgnored() throws {
        let allCases = try cases()
        let completed = try #require(allCases.first)
        let attempts = [QuizAttempt(id: UUID(), quizID: "criminal-law-critical-thinking", correctAnswers: 0, totalQuestions: 10, completedAt: .now)]
        let plan = DailyStudyPlanGenerator.plan(cases: allCases, questions: try questions(),
                                                 completedCaseIDs: [completed.id], quizAttempts: attempts)
        #expect(!plan.tasks.contains { if case .reviseWeakSubject = $0.kind { true } else { false } })
    }

    @Test("Once every case is read, the plan still closes with a critical thinking assessment")
    func everythingReadStillPlansAssessment() throws {
        let allCases = try cases()
        let plan = DailyStudyPlanGenerator.plan(cases: allCases, questions: try questions(),
                                                 completedCaseIDs: Set(allCases.map(\.id)), quizAttempts: [])
        #expect(!plan.tasks.contains { if case .readCase = $0.kind { true } else { false } })
        #expect(plan.tasks.last?.kind == .criticalThinkingAssessment)
    }
}
