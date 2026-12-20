import Foundation
import Testing
@testable import com_srmist_casewise

/// Checks `Data/Cases.generated.json` (the extraction output) against the bundled catalogue.
@MainActor
@Suite("Generated judgment records")
struct GeneratedCasesTests {
    private static var generatedURL: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appending(path: "Data/Cases.generated.json")
    }

    private func loadGenerated() throws -> [LegalCase] {
        try JSONDecoder().decode([LegalCase].self, from: Data(contentsOf: Self.generatedURL))
    }

    @Test("All 11 generated records decode with the existing LegalCase model")
    func decodes() throws {
        let cases = try loadGenerated()
        #expect(cases.count == 11)
        #expect(cases.map(\.id) == (3...13).map { String(format: "case%03d", $0) })
    }

    @Test("Every generated record is bundled unchanged in Cases.json")
    func bundled() throws {
        let bundled = Dictionary(uniqueKeysWithValues: try CaseRepository.loadCases().map { ($0.id, $0) })
        for item in try loadGenerated() {
            #expect(bundled[item.id] == item, "\(item.id)")
        }
    }

    @Test("Every generated record passes CaseRepository validation")
    func validation() throws {
        for item in try loadGenerated() {
            #expect(throws: Never.self, "\(item.id)") { try CaseRepository.validate([item]) }
        }
    }

    @Test("Court metadata resolves to the intended court type and identity")
    func courtMetadata() throws {
        let cases = try loadGenerated()
        let highCourts = cases.filter { $0.resolvedCourtType == .highCourt }
        #expect(Set(highCourts.map(\.id)) == ["case010", "case012", "case013"])
        #expect(CaseLibraryQuery.highCourtNames(in: cases) == ["High Court of Delhi", "High Court of Judicature at Madras"])
        #expect(cases.filter { $0.resolvedCourtType == .supremeCourt }.count == 8)
        #expect(cases.allSatisfy { $0.judgmentDateValue != nil })
        #expect(cases.allSatisfy { !($0.judges ?? []).isEmpty })
    }

    @Test("The original records are still bundled")
    func existingUnaffected() throws {
        let ids = Set(try CaseRepository.loadCases().map(\.id))
        #expect(ids.isSuperset(of: ["case001", "case002"]))
    }
}
