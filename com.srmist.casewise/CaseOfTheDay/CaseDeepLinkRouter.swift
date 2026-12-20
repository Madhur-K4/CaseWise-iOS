import Foundation
import Observation
import OSLog

/// Resolves `casewise://case/<caseID>` links (from the Case of the Day widget) to a case study.
@MainActor
@Observable
final class CaseDeepLinkRouter {
    /// The case whose `CaseStudyView` should be shown. Cleared when the student leaves it.
    var presentedCase: LegalCase?
    /// Set when a link can't be opened, for an alert.
    var failureMessage: String?

    @ObservationIgnored private let lookup: (String) -> LegalCase?
    @ObservationIgnored private let logger = Logger(subsystem: "com.Arnav.com-srmist-casewise", category: "DeepLink")

    init(lookup: @escaping (String) -> LegalCase? = { try? CaseRepository.loadCase(id: $0) }) {
        self.lookup = lookup
    }

    /// Handles a CaseWise URL. Returns `false` for URLs of other schemes, which are left alone.
    /// - Parameter knownCases: Cases outside the bundled library (e.g. today's case from a live feed).
    @discardableResult
    func handle(_ url: URL, knownCases: [LegalCase] = []) -> Bool {
        guard CaseWiseDeepLink.isCaseWiseURL(url) else { return false }
        guard let caseID = CaseWiseDeepLink.caseID(from: url) else {
            logger.error("Rejected malformed link \(url.absoluteString, privacy: .public)")
            failureMessage = "This link doesn't point to a case in CaseWise."
            return true
        }
        guard let legalCase = knownCases.first(where: { $0.id == caseID }) ?? lookup(caseID) else {
            logger.error("No case with ID \(caseID, privacy: .public)")
            failureMessage = "This case is no longer in your CaseWise library."
            return true
        }
        logger.notice("Opening case study \(caseID, privacy: .public) from link")
        failureMessage = nil
        presentedCase = legalCase
        return true
    }
}
