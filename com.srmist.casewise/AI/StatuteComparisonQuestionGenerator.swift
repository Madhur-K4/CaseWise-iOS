import Foundation

/// Generates Critical Thinking's "IPC to BNS" question type: the spec calls for testing
/// understanding of the transition from the old criminal codes to the Bharatiya Nyaya
/// Sanhita-era ones, including corresponding provisions and what changed — never conflating
/// the law as it stood when a case was decided with the law as it reads today.
nonisolated protocol StatuteComparisonQuestionGenerating: Sendable {
    func generateQuestions(for legalCase: LegalCase, count: Int) async throws -> [QuizQuestion]
}

/// Grounded only in the statutes a case actually cites; the model is told to say so rather
/// than invent a corresponding section it doesn't know, which the grounding principle requires.
struct AIStatuteComparisonQuestionGenerator: StatuteComparisonQuestionGenerating {
    var client: any AIChatClient = OpenAICompatibleChatClient()

    func generateQuestions(for legalCase: LegalCase, count: Int = 2) async throws -> [QuizQuestion] {
        let statutes = (legalCase.relevantStatutes ?? []).map(StatuteReference.init)
        guard statutes.contains(where: { $0.era != nil }) else {
            throw StatuteComparisonQuestionGeneratorError.noComparableStatutes
        }
        let raw = try await client.complete(system: Self.systemPrompt, user: Self.userPrompt(for: legalCase, statutes: statutes, count: count))
        let questions = try AICaseQuestionGenerator.parse(raw, caseID: legalCase.id)
        guard questions.count == count else { throw CaseQuestionGeneratorError.countMismatch }
        try CaseRepository.validate(questions, caseIDs: [legalCase.id])
        return questions
    }

    static let systemPrompt = """
    You write multiple-choice questions testing a law student's understanding of India's 2023 \
    criminal law recodification (IPC → Bharatiya Nyaya Sanhita, CrPC → BNSS, Evidence Act → BSA), \
    using one case as the anchor. Base every question only on the statute(s) named for this case. \
    If you are not certain of the exact corresponding section in the other code, write a question \
    about what changed in substance instead of naming an invented section number — never invent a \
    section number you are not sure of. Clearly distinguish "the law when this case was decided" \
    from "the law today". Respond with a JSON array only, no prose, no markdown fences. Each \
    element has exactly these keys: "question" (string), "options" (array of exactly 4 strings), \
    "correctAnswerIndex" (integer 0-3), "explanation" (string), "hint" (string), "citation" \
    (string naming the statute this question is grounded in).
    """

    static func userPrompt(for legalCase: LegalCase, statutes: [StatuteReference], count: Int) -> String {
        let described = statutes.map { statute -> String in
            let era = statute.era.map { ", \($0.rawValue)" } ?? ""
            return "\(statute.act)\(statute.provision.map { ", " + $0 } ?? "")\(era)"
        }
        return """
        Write exactly \(count) IPC/BNS transition MCQs anchored on this case.

        Case: \(legalCase.title)
        Facts: \(legalCase.facts)
        Statutes cited by this case: \(described.joined(separator: "; "))
        """
    }
}

nonisolated enum StatuteComparisonQuestionGeneratorError: LocalizedError, Equatable {
    case noComparableStatutes

    var errorDescription: String? {
        switch self {
        case .noComparableStatutes: "This case cites no statute from the IPC/BNS transition, so no comparison question can be grounded."
        }
    }
}
