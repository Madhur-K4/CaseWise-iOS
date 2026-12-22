import Foundation
import Testing
@testable import com_srmist_casewise

@MainActor
@Suite("Case analysis steps with an AI draft")
struct CaseAnalysisStepTests {
    private func sampleCase() throws -> LegalCase {
        try #require(try CaseRepository.loadCases().first { $0.id == "case001" })
    }

    private static let draft = GeneratedCaseSummary(
        issues: ["Draft issue."], rule: "Draft rule.", statute: "Draft statute.",
        application: "Draft application.", conclusion: "Draft conclusion."
    )

    @Test("Without a draft, steps read the case's own statically-authored fields")
    func withoutDraftUsesStaticFields() throws {
        let legalCase = try sampleCase()
        let steps = CaseAnalysisStep.steps(for: legalCase, framework: .irac)
        let rule = try #require(steps.first { $0.letter == "R" })
        guard case .prose(let text) = rule.body else { Issue.record("Expected prose body"); return }
        #expect(text == (legalCase.rule ?? legalCase.legalPrinciple))
    }

    @Test("With a draft, both IRAC and ISAC read from the same generated summary")
    func draftSuppliesBothFrameworks() throws {
        let legalCase = try sampleCase()
        let irac = CaseAnalysisStep.steps(for: legalCase, framework: .irac, aiDraft: Self.draft)
        let isac = CaseAnalysisStep.steps(for: legalCase, framework: .isac, aiDraft: Self.draft)

        let rule = try #require(irac.first { $0.letter == "R" })
        guard case .prose(let ruleText) = rule.body else { Issue.record("Expected prose body"); return }
        #expect(ruleText == "Draft rule.")

        let statuteStep = try #require(isac.first { $0.letter == "S" })
        guard case .statutes(let note, _) = statuteStep.body else { Issue.record("Expected statutes body"); return }
        #expect(note == "Draft statute.")

        for steps in [irac, isac] {
            let conclusion = try #require(steps.first { $0.letter == "C" })
            guard case .prose(let text) = conclusion.body else { Issue.record("Expected prose body"); continue }
            #expect(text == "Draft conclusion.")
        }
    }

    @Test("A draft's statute note pairs with the case's own structured statute references, not invented ones")
    func draftKeepsRealStatuteReferences() throws {
        let legalCase = try sampleCase()
        let isac = CaseAnalysisStep.steps(for: legalCase, framework: .isac, aiDraft: Self.draft)
        let statuteStep = try #require(isac.first { $0.letter == "S" })
        guard case .statutes(_, let references) = statuteStep.body else { Issue.record("Expected statutes body"); return }
        #expect(references == legalCase.statuteReferences)
    }
}
