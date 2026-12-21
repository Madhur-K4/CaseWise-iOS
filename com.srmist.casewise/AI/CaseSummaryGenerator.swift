import Foundation

/// An IRAC/ISAC analysis generated from a case's own verified text.
///
/// This fills the same fields `CaseAnalysisStep.steps(for:framework:)` already reads from
/// `LegalCase` (`issues`, `rule`, `statute`, `application`, `conclusion`) — generation
/// populates those fields, it doesn't add new ones. Callers decide how to use a generated
/// summary (e.g. showing it as a draft); this type never writes back into the bundled catalogue.
nonisolated struct GeneratedCaseSummary: Equatable, Sendable {
    let issues: [String]
    let rule: String
    let statute: String
    let application: String
    let conclusion: String
}

nonisolated protocol CaseSummaryGenerating: Sendable {
    /// Both IRAC (`issues`/`rule`/`application`/`conclusion`) and ISAC
    /// (`issues`/`statute`/`application`/`conclusion`) read from one generated summary,
    /// so the two formats stay consistent, per the product spec.
    func generateSummary(for legalCase: LegalCase) async throws -> GeneratedCaseSummary
}

nonisolated enum CaseSummaryGeneratorError: LocalizedError, Equatable {
    case malformedOutput
    case incompleteOutput

    var errorDescription: String? {
        switch self {
        case .malformedOutput: "The AI endpoint did not return a well-formed case summary."
        case .incompleteOutput: "The AI endpoint left one or more required summary fields blank."
        }
    }
}

/// Generates an IRAC/ISAC summary grounded only in one case's own facts, issue, judgment and
/// legal principle — never from outside knowledge of the case or invented legal provisions.
struct AICaseSummaryGenerator: CaseSummaryGenerating {
    var client: any AIChatClient = OpenAICompatibleChatClient()

    func generateSummary(for legalCase: LegalCase) async throws -> GeneratedCaseSummary {
        let raw = try await client.complete(system: Self.systemPrompt, user: Self.userPrompt(for: legalCase))
        return try Self.parse(raw)
    }

    static let systemPrompt = """
    You summarise one law-school case study strictly from the text given to you. Never invent \
    facts, statutory provisions, judicial reasoning or a conclusion that isn't supported by that \
    text. Respond with a JSON object only, no prose, no markdown fences, with exactly these keys: \
    "issues" (array of strings, the legal issue(s) before the court), "rule" (string, the legal \
    test or principle applied), "statute" (string, the statutory provisions relied on, or "Not \
    specified in the judgment" if none are given), "application" (string, how the court applied \
    the rule/statute to these facts), "conclusion" (string, the court's actual decision).
    """

    static func userPrompt(for legalCase: LegalCase) -> String {
        var sections: [String] = [
            "Title: \(legalCase.title)",
            "Facts: \(legalCase.facts)",
            "Legal issue: \(legalCase.legalIssue)",
            "Judgment: \(legalCase.judgment)",
            "Legal principle: \(legalCase.legalPrinciple)",
        ]
        if let statutes = legalCase.relevantStatutes, !statutes.isEmpty {
            sections.append("Relevant statutes: \(statutes.joined(separator: "; "))")
        }
        if let history = legalCase.proceduralHistory { sections.append("Procedural history: \(history)") }
        if let reasoning = legalCase.courtReasoning { sections.append("Court's reasoning: \(reasoning)") }
        return "Summarise this case study in IRAC/ISAC form, using only the text below.\n\n" + sections.joined(separator: "\n")
    }

    static func parse(_ text: String) throws -> GeneratedCaseSummary {
        let trimmed = text
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "```json", with: "")
            .replacingOccurrences(of: "```", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard let data = trimmed.data(using: .utf8),
              let payload = try? JSONDecoder().decode(GeneratedSummaryPayload.self, from: data) else {
            throw CaseSummaryGeneratorError.malformedOutput
        }
        let fields = [payload.rule, payload.statute, payload.application, payload.conclusion]
        guard !payload.issues.isEmpty,
              payload.issues.allSatisfy({ !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }),
              fields.allSatisfy({ !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }) else {
            throw CaseSummaryGeneratorError.incompleteOutput
        }
        return GeneratedCaseSummary(issues: payload.issues, rule: payload.rule, statute: payload.statute,
                                     application: payload.application, conclusion: payload.conclusion)
    }
}

private nonisolated struct GeneratedSummaryPayload: Decodable {
    let issues: [String]
    let rule: String
    let statute: String
    let application: String
    let conclusion: String
}
