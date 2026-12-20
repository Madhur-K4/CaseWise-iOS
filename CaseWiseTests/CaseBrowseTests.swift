import Foundation
import Testing
@testable import com_srmist_casewise

private func makeCase(_ id: String, _ fields: [String: Any] = [:]) throws -> LegalCase {
    var record: [String: Any] = [
        "id": id, "title": "\(id) v. State", "year": 2020, "topic": "Criminal Law",
        "facts": "Facts.", "legalIssue": "Issue.", "judgment": "Judgment.", "legalPrinciple": "Principle.",
        "sourceURL": "https://example.gov.in/judgment.pdf",
    ]
    record.merge(fields) { _, new in new }
    return try JSONDecoder().decode(LegalCase.self, from: JSONSerialization.data(withJSONObject: record))
}

@MainActor
@Suite("Subjects, statutes and browse rows")
struct CaseBrowseTests {
    @Test("Statutes map to subjects, old and new codes alike")
    func subjectsFromStatutes() throws {
        let item = try makeCase("a", ["relevantStatutes": [
            "Indian Penal Code, 1860, section 302",
            "Bharatiya Nagarik Suraksha Sanhita, 2023, section 528",
            "Indian Evidence Act, 1872, section 27",
            "Bharatiya Nyaya Sanhita, 2023, section 296(b)",
            "Dowry Prohibition Act, 1961, section 4",
        ]])
        #expect(item.subjects == [.penalCode, .criminalProcedure, .evidence])
        #expect(item.primarySubject == .penalCode)
    }

    @Test("A statute splits into its Act and provision")
    func statuteReference() {
        let ipc = StatuteReference("Indian Penal Code, 1860, section 300, Exception 1")
        #expect(ipc.act == "Indian Penal Code, 1860")
        #expect(ipc.provision == "section 300, Exception 1")
        #expect(ipc.shortAct == "IPC")
        let constitution = StatuteReference("Constitution of India, Articles 14 and 32")
        #expect(constitution.shortAct == "Constitution")
        #expect(constitution.provision == "Articles 14 and 32")
        let act = StatuteReference("Criminal Law (Amendment) Act, 1983 (Act 43 of 1983)")
        #expect(act.provision == nil)
    }

    @Test("Every bundled case has at least one subject")
    func bundledCasesHaveSubjects() throws {
        #expect(try CaseRepository.loadCases().allSatisfy { !$0.subjects.isEmpty })
    }

    @Test("Recommendations skip read cases and favour shared topics")
    func recommendations() throws {
        let read = try makeCase("read", ["legalTopics": ["Dowry", "Cruelty"]])
        let similar = try makeCase("similar", ["legalTopics": ["Dowry"], "year": 1990])
        let other = try makeCase("other", ["legalTopics": ["Theft"], "year": 2024])
        let recommender = CaseRecommender(completedIDs: ["read"])
        let result = recommender.recommended([read, similar, other])
        #expect(result.cases.map(\.id) == ["similar", "other"])
        #expect(result.because?.id == "read")
    }

    @Test("Top cases put the Supreme Court first")
    func topCases() throws {
        let high = try makeCase("high", ["court": "High Court of Delhi", "citation": "A · B · C"])
        let supreme = try makeCase("supreme", ["court": "Supreme Court of India"])
        #expect(CaseRecommender().topCases([high, supreme]).map(\.id) == ["supreme", "high"])
    }

    @Test("Sentences split without breaking on section abbreviations")
    func sentenceSplitting() {
        let sentences = SentenceSplitter.sentences(in: "The court applied s. 300 IPC. The appeal was dismissed.")
        #expect(sentences.count == 2)
        #expect(sentences.last == "The appeal was dismissed.")
    }
}
