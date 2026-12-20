import Foundation
import OSLog

/// A verified judgment that may become the Case of the Day.
nonisolated struct DailyCaseCandidate: Sendable, Hashable {
    let legalCase: LegalCase
    /// When CaseWise published the judgment to its latest-judgments feed, when known.
    var publishedAt: Date?
}

/// Supplies Case of the Day candidates.
///
/// The bundled curated library (`BundledCaseLibrarySource`) is the development fallback. A live
/// latest-judgments backend can be connected later by conforming to this protocol and passing
/// it to `DailyCaseService(latestJudgments:)`; the widget doesn't change. No live source exists yet.
protocol DailyCaseCandidateSource {
    /// Short name used in logs.
    var name: String { get }
    /// Verified judgments only. Return an empty array when the source has nothing to offer.
    func candidates() async throws -> [DailyCaseCandidate]
}

/// The offline, curated `Cases.json` library.
struct BundledCaseLibrarySource: DailyCaseCandidateSource {
    var bundle: Bundle = .main
    var name: String { "Bundled case library" }

    func candidates() async throws -> [DailyCaseCandidate] {
        try CaseRepository.loadCases(from: bundle).map { DailyCaseCandidate(legalCase: $0) }
    }
}

/// What has been selected so far: today's case and the rotation it belongs to.
nonisolated struct DailyCaseSelectionState: Codable, Equatable, Sendable {
    /// Local day of the current selection, "yyyy-MM-dd".
    var dayKey: String?
    var caseID: String?
    var publishedAt: Date?
    /// Cases already shown in the current rotation, oldest first. A case isn't repeated until
    /// every other eligible case has been shown.
    var shownInRotation: [String] = []
}

/// Today's selection.
struct DailyCaseSelection: Equatable {
    let legalCase: LegalCase
    let widgetData: DailyCaseWidgetData
    let sourceName: String
}

enum DailyCaseServiceError: LocalizedError, Equatable {
    case noEligibleCases

    var errorDescription: String? {
        "No verified case is available for the Case of the Day."
    }
}

/// Chooses the Case of the Day. Selection runs in the app only; the widget reads the result.
///
/// - The same case is kept for the whole local day.
/// - Candidates come from the latest-judgments feed when it is connected and returns cases,
///   otherwise from the bundled library.
/// - Only verified records are eligible: official court, https source URL and a judgment date.
/// - Order within a rotation: cases mapped to the student's syllabus first, then the most
///   recently published or decided. A case isn't repeated until all others have been shown,
///   and a new rotation never starts with yesterday's case.
final class DailyCaseService {
    static let stateKey = "casewise.dailyCase.selectionState"

    private let latestJudgments: (any DailyCaseCandidateSource)?
    private let fallback: any DailyCaseCandidateSource
    private let defaults: UserDefaults
    private let calendar: Calendar
    private let logger = Logger(subsystem: "com.Arnav.com-srmist-casewise", category: "CaseOfTheDay")

    init(latestJudgments: (any DailyCaseCandidateSource)? = nil,
         fallback: any DailyCaseCandidateSource = BundledCaseLibrarySource(),
         defaults: UserDefaults? = CaseWiseAppGroup.sharedDefaults,
         calendar: Calendar = .current) {
        self.latestJudgments = latestJudgments
        self.fallback = fallback
        // Selection state is app-only, so standard defaults are an acceptable fallback here.
        self.defaults = defaults ?? .standard
        self.calendar = calendar
    }

    var state: DailyCaseSelectionState {
        guard let data = defaults.data(forKey: Self.stateKey),
              let state = try? JSONDecoder().decode(DailyCaseSelectionState.self, from: data) else {
            return DailyCaseSelectionState()
        }
        return state
    }

    /// Today's case, selecting a new one when the day has changed.
    /// - Parameter forceNewSelection: Treats today's case as already shown and picks the next one.
    func selectCase(now: Date = .now, syllabusCaseIDs: Set<String> = [],
                    forceNewSelection: Bool = false) async throws -> DailyCaseSelection {
        let (candidates, sourceName) = await loadCandidates()
        let eligible = Dictionary(
            candidates.filter { Self.isEligible($0.legalCase) }.map { ($0.legalCase.id, $0) },
            uniquingKeysWith: { first, _ in first }
        )
        guard !eligible.isEmpty else { throw DailyCaseServiceError.noEligibleCases }

        let todayKey = dayKey(for: now)
        var current = state

        if !forceNewSelection, current.dayKey == todayKey,
           let caseID = current.caseID, let kept = eligible[caseID] {
            return try selection(for: kept, now: now, sourceName: sourceName)
        }

        let ranked = eligible.values.sorted { lhs, rhs in
            let lhsRelevant = syllabusCaseIDs.contains(lhs.legalCase.id)
            let rhsRelevant = syllabusCaseIDs.contains(rhs.legalCase.id)
            if lhsRelevant != rhsRelevant { return lhsRelevant }
            let lhsDate = lhs.publishedAt ?? lhs.legalCase.sortDate
            let rhsDate = rhs.publishedAt ?? rhs.legalCase.sortDate
            if lhsDate != rhsDate { return lhsDate > rhsDate }
            return lhs.legalCase.id < rhs.legalCase.id
        }

        // Drop cases that have left the library from the rotation history.
        var shown = current.shownInRotation.filter { eligible[$0] != nil }
        var remaining = ranked.filter { !shown.contains($0.legalCase.id) }
        if remaining.isEmpty {
            // Every case has been shown: start a new rotation, but not with the previous case.
            shown = []
            remaining = ranked.count > 1 ? ranked.filter { $0.legalCase.id != current.caseID } : ranked
        }
        guard let pick = remaining.first else { throw DailyCaseServiceError.noEligibleCases }

        current = DailyCaseSelectionState(
            dayKey: todayKey,
            caseID: pick.legalCase.id,
            publishedAt: pick.publishedAt,
            shownInRotation: shown + [pick.legalCase.id]
        )
        saveState(current)
        logger.info("Selected \(pick.legalCase.id, privacy: .public) for \(todayKey, privacy: .public) from \(sourceName, privacy: .public)")
        return try selection(for: pick, now: now, sourceName: sourceName)
    }

    /// Whether a record carries the verified fields the Case of the Day displays.
    nonisolated static func isEligible(_ legalCase: LegalCase) -> Bool {
        guard let court = legalCase.court, !court.trimmingCharacters(in: .whitespaces).isEmpty else { return false }
        return legalCase.officialSourceURL != nil && legalCase.judgmentDateValue != nil
    }

    private func loadCandidates() async -> ([DailyCaseCandidate], String) {
        if let latestJudgments {
            do {
                let latest = try await latestJudgments.candidates()
                if !latest.isEmpty { return (latest, latestJudgments.name) }
            } catch {
                logger.error("\(latestJudgments.name, privacy: .public) failed: \(error.localizedDescription, privacy: .public)")
            }
        }
        do {
            return (try await fallback.candidates(), fallback.name)
        } catch {
            logger.error("\(self.fallback.name, privacy: .public) failed: \(error.localizedDescription, privacy: .public)")
            return ([], fallback.name)
        }
    }

    private func selection(for candidate: DailyCaseCandidate, now: Date, sourceName: String) throws -> DailyCaseSelection {
        guard let data = DailyCaseWidgetData(legalCase: candidate.legalCase,
                                             selectedDate: calendar.startOfDay(for: now),
                                             publishedAt: candidate.publishedAt) else {
            throw DailyCaseServiceError.noEligibleCases
        }
        return DailyCaseSelection(legalCase: candidate.legalCase, widgetData: data, sourceName: sourceName)
    }

    private func dayKey(for date: Date) -> String {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }

    private func saveState(_ state: DailyCaseSelectionState) {
        if let data = try? JSONEncoder().encode(state) {
            defaults.set(data, forKey: Self.stateKey)
        }
    }
}
