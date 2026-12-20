import Foundation

/// Ranks cases for the browse rows on the Cases tab. Pure, so it can be unit tested.
nonisolated struct CaseRecommender: Sendable {
    var completedIDs: Set<String> = []
    var bookmarkedIDs: Set<String> = []
    var syllabusIDs: Set<String> = []
    /// Number of practice questions per case ID.
    var questionCounts: [String: Int] = [:]

    /// "Top" cases: Supreme Court rulings first, then the most cited and most practised.
    func topCases(_ cases: [LegalCase], limit: Int = 10) -> [LegalCase] {
        Array(cases.sorted { score(top: $0) > score(top: $1) }.prefix(limit))
    }

    private func score(top item: LegalCase) -> Int {
        (item.resolvedCourtType == .supremeCourt ? 100 : 0)
            + item.allCitations.count * 10
            + questionCounts[item.id, default: 0]
    }

    /// Unread cases closest to what the student has read or saved, with syllabus cases boosted.
    /// Returns the case the top pick was matched on, for a "Because you read …" subtitle.
    func recommended(_ cases: [LegalCase], limit: Int = 10) -> (cases: [LegalCase], because: LegalCase?) {
        let history = cases.filter { completedIDs.contains($0.id) || bookmarkedIDs.contains($0.id) }
        let candidates = cases.filter { !completedIDs.contains($0.id) }
        guard !candidates.isEmpty else { return ([], nil) }

        func overlap(_ lhs: LegalCase, _ rhs: LegalCase) -> Int {
            let topics = Set((lhs.legalTopics ?? []).map { $0.lowercased() })
                .intersection((rhs.legalTopics ?? []).map { $0.lowercased() }).count
            let subjects = Set(lhs.subjects).intersection(rhs.subjects).count
            return topics * 3 + subjects
        }

        let ranked = candidates.map { candidate -> (LegalCase, Int, LegalCase?) in
            let best = history.filter { $0.id != candidate.id }.max { overlap(candidate, $0) < overlap(candidate, $1) }
            let similarity = best.map { overlap(candidate, $0) } ?? 0
            let syllabusBoost = syllabusIDs.contains(candidate.id) ? 4 : 0
            return (candidate, similarity + syllabusBoost, best)
        }
        .sorted { $0.1 != $1.1 ? $0.1 > $1.1 : $0.0.sortDate > $1.0.sortDate }

        let because = ranked.first.flatMap { $0.1 > 0 ? $0.2 : nil }
        return (Array(ranked.prefix(limit).map(\.0)), because)
    }
}
