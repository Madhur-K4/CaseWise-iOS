import Foundation

/// A case record backed by the bundled, offline JSON catalogue.
/// Optional analysis fields stay absent until supported by a verified source.
///
/// Every field added after the original catalogue is optional, so existing records keep
/// decoding unchanged. Values that can be read from existing fields are derived rather than
/// duplicated in JSON (see `resolvedCourtType` and `allCitations`).
nonisolated struct LegalCase: Codable, Identifiable, Hashable, Sendable {
    let id: String
    let title: String
    let year: Int
    let topic: String
    let facts: String
    let legalIssue: String
    let judgment: String
    let legalPrinciple: String
    /// Official court or judgment source URL.
    let sourceURL: String
    /// Official court name, e.g. "Supreme Court of India" or "High Court of Judicature at Bombay".
    let court: String?
    /// Verified status of the court case, e.g. "Closed". Independent of the student's progress.
    let caseStatus: String?
    /// Judgment date as printed, in "d MMMM yyyy" form, e.g. "24 November 1961".
    let judgmentDate: String?
    /// Citation(s) as printed. Several citations are separated by " · ".
    let citation: String?
    /// Broad legal category, e.g. "Criminal Law".
    let category: String?
    let relevantStatutes: [String]?
    let issues: [String]?
    let rule: String?
    let statute: String?
    let proceduralHistory: String?
    let arguments: String?
    let courtReasoning: String?
    let application: String?
    let conclusion: String?
    let summary: String?
    let sourceReferences: [String]?

    // MARK: Fields added for the unified case library (all optional)

    /// Explicit court type. When absent it is derived from the official `court` name.
    let courtType: CourtType?
    /// Use when citations need to be listed individually; otherwise `citation` is split.
    let citations: [String]?
    /// Legal topics the judgment addresses, e.g. "Grave and sudden provocation".
    /// Used for search and mapping suggestions only, never to map automatically.
    let legalTopics: [String]?
    /// Judges on the bench, as printed in the judgment.
    let judges: [String]?
    /// Advocates who appeared, as printed, with the party they represented in brackets.
    let counsel: [String]?

    var displayCategory: String { category ?? topic }
}

/// The court level of a judgment.
nonisolated enum CourtType: String, Codable, CaseIterable, Sendable {
    case supremeCourt = "Supreme Court"
    case highCourt = "High Court"

    /// Classifies an official court name. Returns `nil` for courts outside the library's scope.
    init?(officialCourtName name: String) {
        let lowered = name.lowercased()
        if lowered.contains("supreme court of india") || lowered == "supreme court" {
            self = .supremeCourt
        } else if lowered.contains("high court") {
            self = .highCourt
        } else {
            return nil
        }
    }
}

/// Verified court-case status values recognised by the library.
nonisolated enum VerifiedCaseStatus: String, CaseIterable, Sendable {
    case closed = "Closed"
    case pending = "Pending"

    init?(recordValue: String?) {
        guard let value = recordValue?.trimmingCharacters(in: .whitespacesAndNewlines) else { return nil }
        guard let match = Self.allCases.first(where: { $0.rawValue.caseInsensitiveCompare(value) == .orderedSame }) else {
            return nil
        }
        self = match
    }
}

extension LegalCase {
    /// The explicit `courtType`, or the type implied by the official court name.
    nonisolated var resolvedCourtType: CourtType? {
        courtType ?? court.flatMap(CourtType.init(officialCourtName:))
    }

    nonisolated var verifiedStatus: VerifiedCaseStatus? { VerifiedCaseStatus(recordValue: caseStatus) }

    /// Every citation, from `citations` when present, otherwise from the " · " separated `citation`.
    nonisolated var allCitations: [String] {
        if let citations, !citations.isEmpty { return citations }
        return citation?
            .components(separatedBy: " · ")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty } ?? []
    }

    /// The parsed judgment date, if `judgmentDate` is present and well formed.
    nonisolated var judgmentDateValue: Date? {
        guard let judgmentDate else { return nil }
        return Self.judgmentDateFormat.date(from: judgmentDate)
    }

    /// Date used for "Most recent" sorting: the judgment date, else 1 January of `year`.
    nonisolated var sortDate: Date {
        judgmentDateValue
            ?? Calendar(identifier: .gregorian).date(from: DateComponents(year: year, month: 1, day: 1))
            ?? .distantPast
    }

    nonisolated var officialSourceURL: URL? {
        guard let url = URL(string: sourceURL), url.scheme == "https", url.host() != nil else { return nil }
        return url
    }

    private nonisolated static var judgmentDateFormat: DateFormatter {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        formatter.dateFormat = "d MMMM yyyy"
        formatter.isLenient = false
        return formatter
    }
}
