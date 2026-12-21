import Foundation

/// One task in a day's study plan.
nonisolated struct StudyTask: Identifiable, Equatable, Sendable {
    nonisolated enum Kind: Equatable, Sendable {
        case readCase(caseID: String)
        case readSummaries(caseID: String)
        case casePractice(caseID: String)
        case reviseWeakSubject(LegalSubject)
        case criticalThinkingAssessment
    }

    let kind: Kind
    let title: String
    let detail: String
    var id: String {
        switch kind {
        case .readCase(let caseID): "readCase-\(caseID)"
        case .readSummaries(let caseID): "readSummaries-\(caseID)"
        case .casePractice(let caseID): "casePractice-\(caseID)"
        case .reviseWeakSubject(let subject): "revise-\(subject.rawValue)"
        case .criticalThinkingAssessment: "criticalThinking"
        }
    }
}

nonisolated struct DailyStudyPlan: Equatable, Sendable {
    let tasks: [StudyTask]
}

/// Builds the personalised daily plan the product spec describes: pick up where the student
/// left off, surface the weakest subject from their own quiz history, and close with a
/// Critical Thinking assessment — all derived from syllabus progress and performance, pure
/// and synchronous so it needs no AI endpoint and is trivially testable.
nonisolated enum DailyStudyPlanGenerator {
    static func plan(cases: [LegalCase], questions: [QuizQuestion],
                     completedCaseIDs: Set<String>, quizAttempts: [QuizAttempt]) -> DailyStudyPlan {
        var tasks: [StudyTask] = []
        let questionsByCaseID = Dictionary(grouping: questions, by: \.caseID)

        if let nextCase = nextCase(cases, questionsByCaseID: questionsByCaseID, completedCaseIDs: completedCaseIDs) {
            tasks.append(StudyTask(kind: .readCase(caseID: nextCase.id),
                                    title: "Study a case on \(nextCase.displayCategory)", detail: nextCase.title))
            tasks.append(StudyTask(kind: .readSummaries(caseID: nextCase.id),
                                    title: "Read its IRAC and ISAC summaries", detail: nextCase.title))
            if let count = questionsByCaseID[nextCase.id]?.count, count > 0 {
                tasks.append(StudyTask(kind: .casePractice(caseID: nextCase.id),
                                        title: "Attempt \(count) case-based MCQ\(count == 1 ? "" : "s")", detail: nextCase.title))
            }
        }

        if let weak = weakestSubject(cases: cases, completedCaseIDs: completedCaseIDs, quizAttempts: quizAttempts) {
            tasks.append(StudyTask(kind: .reviseWeakSubject(weak), title: "Revise \(weak.rawValue)",
                                    detail: "Your lowest-scoring subject so far"))
        }

        if !completedCaseIDs.isEmpty {
            tasks.append(StudyTask(kind: .criticalThinkingAssessment, title: "Complete a critical thinking assessment",
                                    detail: "Drawing on everything you've studied so far"))
        }
        return DailyStudyPlan(tasks: tasks)
    }

    /// The first unread case with practice questions, else any unread case.
    private static func nextCase(_ cases: [LegalCase], questionsByCaseID: [String: [QuizQuestion]],
                                  completedCaseIDs: Set<String>) -> LegalCase? {
        let unread = cases.filter { !completedCaseIDs.contains($0.id) }
        return unread.first { !(questionsByCaseID[$0.id]?.isEmpty ?? true) } ?? unread.first
    }

    /// The subject with the lowest average score across completed cases' quiz attempts.
    /// `nil` until the student has at least one scored attempt tied to a known subject.
    private static func weakestSubject(cases: [LegalCase], completedCaseIDs: Set<String>,
                                        quizAttempts: [QuizAttempt]) -> LegalSubject? {
        let casesByID = Dictionary(uniqueKeysWithValues: cases.map { ($0.id, $0) })
        var scoresBySubject: [LegalSubject: [Int]] = [:]
        for attempt in quizAttempts {
            guard attempt.quizID.hasPrefix("case-") else { continue }
            let caseID = String(attempt.quizID.dropFirst("case-".count))
            guard completedCaseIDs.contains(caseID), let subject = casesByID[caseID]?.primarySubject else { continue }
            scoresBySubject[subject, default: []].append(attempt.percentage)
        }
        return scoresBySubject
            .mapValues { Double($0.reduce(0, +)) / Double($0.count) }
            .min { $0.value < $1.value }?
            .key
    }
}
