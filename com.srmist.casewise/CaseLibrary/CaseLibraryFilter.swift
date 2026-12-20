import Foundation

/// Filters for the unified case library. All of them work on the same case collection, so one
/// judgment can appear under several filters (for example Supreme Court and Syllabus).
nonisolated enum CaseLibraryFilter: String, CaseIterable, Identifiable, Sendable {
    case all = "All"
    case supremeCourt = "Supreme Court"
    case highCourt = "High Court"
    case syllabus = "Syllabus"
    case closed = "Closed"

    var id: String { rawValue }
}

/// Pure filtering, searching and sorting for the case library, kept out of the view for testing.
nonisolated struct CaseLibraryQuery: Sendable {
    var filter: CaseLibraryFilter = .all
    /// Restricts the High Court filter to one court, e.g. "High Court of Judicature at Bombay".
    var highCourtName: String?
    var searchText = ""
    var newestFirst = true
    /// Case IDs the student has mapped to their current syllabus.
    var syllabusCaseIDs: Set<String> = []

    func apply(to cases: [LegalCase]) -> [LegalCase] {
        cases
            .filter { matchesFilter($0) && matchesSearch($0) }
            .sorted { lhs, rhs in
                if lhs.sortDate != rhs.sortDate {
                    return newestFirst ? lhs.sortDate > rhs.sortDate : lhs.sortDate < rhs.sortDate
                }
                return lhs.title.localizedCaseInsensitiveCompare(rhs.title) == .orderedAscending
            }
    }

    func matchesFilter(_ item: LegalCase) -> Bool {
        switch filter {
        case .all:
            return true
        case .supremeCourt:
            return item.resolvedCourtType == .supremeCourt
        case .highCourt:
            guard item.resolvedCourtType == .highCourt else { return false }
            return highCourtName.map { $0 == item.court } ?? true
        case .syllabus:
            return syllabusCaseIDs.contains(item.id)
        case .closed:
            return item.verifiedStatus == .closed
        }
    }

    /// Searches titles (which name the parties), citations, legal topics and statutes.
    func matchesSearch(_ item: LegalCase) -> Bool {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return true }
        var searchable = [
            item.title, item.topic, item.displayCategory, item.facts, item.legalIssue,
            item.court ?? "", item.legalPrinciple, item.judgmentDate ?? "", String(item.year),
        ]
        searchable += item.allCitations
        searchable += item.legalTopics ?? []
        searchable += item.relevantStatutes ?? []
        searchable += item.sourceReferences ?? []
        searchable += item.judges ?? []
        searchable += item.counsel ?? []
        return searchable.contains { $0.localizedCaseInsensitiveContains(query) }
    }

    /// Distinct official High Court names, so each court keeps its own identity.
    static func highCourtNames(in cases: [LegalCase]) -> [String] {
        Set(cases.filter { $0.resolvedCourtType == .highCourt }.compactMap(\.court)).sorted()
    }
}

extension LegalCase {
    /// Short label for the court badge. High Courts keep their individual names.
    nonisolated var courtBadgeText: String {
        switch resolvedCourtType {
        case .supremeCourt: "Supreme Court"
        case .highCourt: court ?? "High Court"
        case nil: court.flatMap { $0.isEmpty ? nil : $0 } ?? "Court unavailable"
        }
    }
}
