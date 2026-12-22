import Foundation

/// Generates practice MCQs from a single case study, immediately after the student
/// studies it — distinct from Critical Thinking, which draws on everything studied so far.
nonisolated protocol CaseQuestionGenerating: Sendable {
    func generateQuestions(for legalCase: LegalCase, count: Int) async throws -> [QuizQuestion]
}

nonisolated enum CaseQuestionGeneratorError: LocalizedError, Equatable {
    case malformedOutput
    case countMismatch

    var errorDescription: String? {
        switch self {
        case .malformedOutput: "The AI endpoint did not return a well-formed list of questions."
        case .countMismatch: "The AI endpoint returned a different number of questions than asked for."
        }
    }
}

/// Produces MCQs grounded only in a case's own verified text (facts, issue, reasoning,
/// statutes, conclusion) — never from unrelated material. Every question carries a hint
/// and a citation, per the product spec; both are validated the same way bundled
/// questions are, so a malformed or ungrounded completion is rejected, not shown.
struct AICaseQuestionGenerator: CaseQuestionGenerating {
    var client: any AIChatClient = OpenAICompatibleChatClient()

    func generateQuestions(for legalCase: LegalCase, count: Int = 4) async throws -> [QuizQuestion] {
        let raw = try await client.completeStructured(system: Self.systemPrompt, user: Self.userPrompt(for: legalCase, count: count),
                                                        schemaName: "case_questions", schema: Self.outputSchema(count: count))
        let questions = try Self.parse(raw, caseID: legalCase.id)
        guard questions.count == count else { throw CaseQuestionGeneratorError.countMismatch }
        try CaseRepository.validate(questions, caseIDs: [legalCase.id])
        return questions
    }

    static let systemPrompt = """
    You write multiple-choice questions for law students, based strictly on one case study. \
    Every fact, issue, statute and conclusion you reference must come from the case text given \
    to you — never invent facts, provisions, reasoning or outcomes that aren't there. "options" \
    has exactly 4 strings, "correctAnswerIndex" is 0-3, "hint" nudges towards the right approach, \
    "citation" references the case's own facts/judgment text, never an invented paragraph number.
    """

    /// Mirrors `GeneratedQuestionPayload` exactly, with exactly `count` items, so a
    /// schema-constrained server can't return anything `parse` would reject.
    static func outputSchema(count: Int) -> AIJSONSchema {
        let item = AIJSONSchema.object(
            properties: [
                ("question", .string),
                ("options", .array(items: .string, minItems: 4, maxItems: 4)),
                ("correctAnswerIndex", .integer),
                ("explanation", .string),
                ("hint", .string),
                ("citation", .string),
            ],
            required: ["question", "options", "correctAnswerIndex", "explanation", "hint", "citation"]
        )
        return .array(items: item, minItems: count, maxItems: count)
    }

    static func userPrompt(for legalCase: LegalCase, count: Int) -> String {
        var sections: [String] = [
            "Title: \(legalCase.title)",
            "Facts: \(legalCase.facts)",
            "Legal issue: \(legalCase.legalIssue)",
            "Judgment: \(legalCase.judgment)",
            "Legal principle: \(legalCase.legalPrinciple)",
        ]
        if let statute = legalCase.statute { sections.append("Statute: \(statute)") }
        if let statutes = legalCase.relevantStatutes, !statutes.isEmpty {
            sections.append("Relevant statutes: \(statutes.joined(separator: "; "))")
        }
        if let conclusion = legalCase.conclusion { sections.append("Conclusion: \(conclusion)") }
        return "Write exactly \(count) MCQs from this case study only.\n\n" + sections.joined(separator: "\n")
    }

    /// A completion may be wrapped in markdown fences despite instructions; strip those before decoding.
    static func parse(_ text: String, caseID: String) throws -> [QuizQuestion] {
        let trimmed = text
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "```json", with: "")
            .replacingOccurrences(of: "```", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard let data = trimmed.data(using: .utf8),
              let payloads = try? JSONDecoder().decode([GeneratedQuestionPayload].self, from: data) else {
            throw CaseQuestionGeneratorError.malformedOutput
        }
        return payloads.enumerated().map { index, payload in
            QuizQuestion(
                id: "ai-\(caseID)-\(index)-\(UUID().uuidString.prefix(8))",
                caseID: caseID,
                question: payload.question,
                options: payload.options,
                correctAnswerIndex: payload.correctAnswerIndex,
                explanation: payload.explanation,
                topicID: nil,
                topic: nil,
                difficulty: nil,
                hint: payload.hint,
                citation: payload.citation
            )
        }
    }
}

private nonisolated struct GeneratedQuestionPayload: Decodable {
    let question: String
    let options: [String]
    let correctAnswerIndex: Int
    let explanation: String
    let hint: String
    let citation: String
}
