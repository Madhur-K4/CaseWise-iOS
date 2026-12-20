import Foundation

// Compiled into both the CaseWise app and CaseWiseWidgetExtension (the CaseWiseShared folder
// is a member of both targets). Keep it Foundation-only so the widget stays lightweight.

/// The App Group both targets are entitled to. It must match the entitlements files.
nonisolated enum CaseWiseAppGroup {
    static let identifier = "group.com.Arnav.com-srmist-casewise"

    /// Defaults shared by the app and the widget. `nil` when the App Group isn't configured.
    static var sharedDefaults: UserDefaults? { UserDefaults(suiteName: identifier) }
}

/// The widget kind the app reloads with `WidgetCenter.shared.reloadTimelines(ofKind:)`.
nonisolated enum CaseOfTheDayWidgetKind {
    static let kind = "CaseOfTheDayWidget"
}

/// The lightweight record of today's selected case that the widget displays.
///
/// The app builds it from a verified `LegalCase` (see `DailyCaseWidgetData+LegalCase.swift`);
/// every value is copied or derived from that record and never invented. The widget only reads it.
nonisolated struct DailyCaseWidgetData: Codable, Hashable, Sendable {
    /// Bumped when the stored shape changes, so older payloads are treated as invalid.
    static let currentSchemaVersion = 1

    var schemaVersion: Int = DailyCaseWidgetData.currentSchemaVersion
    /// `LegalCase.id`, used by the widget's deep link.
    let caseID: String
    /// Full title as printed.
    let title: String
    /// The title without trailing party descriptors ("& Ors.", ", Rep. by …"), for small layouts.
    let shortTitle: String
    /// Official court name, e.g. "High Court of Judicature at Madras".
    let courtName: String
    /// Compact court name, e.g. "Madras High Court".
    let courtShortName: String
    /// "Supreme Court" or "High Court", when known.
    let courtType: String?
    /// The judgment date as printed in the record, when available.
    let judgmentDate: Date?
    let judgmentYear: Int
    /// When CaseWise published the judgment to its latest-judgments feed, when known.
    let publishedAt: Date?
    /// The opening sentence(s) of the verified summary, when the record has one.
    let shortSummary: String?
    let legalTopic: String
    /// The first citation, when the record has one.
    let citation: String?
    /// Official court or judgment source URL.
    let sourceURL: String
    /// Start of the local day this case was selected for.
    let selectedDate: Date

    /// Rejects payloads from another schema version or with missing identity fields.
    var isValid: Bool {
        schemaVersion == Self.currentSchemaVersion
            && !caseID.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    /// Whether this case was selected for the local day containing `date`.
    func isSelected(forDayContaining date: Date, calendar: Calendar = .current) -> Bool {
        calendar.isDate(selectedDate, inSameDayAs: date)
    }
}

/// Reads and writes today's case in the App Group's shared defaults.
nonisolated struct DailyCaseWidgetStore {
    /// What the widget finds in the shared container.
    enum Snapshot: Equatable, Sendable {
        /// The app hasn't saved a case yet, or the App Group is unavailable.
        case missing
        /// A payload exists but can't be decoded or fails validation.
        case invalid
        /// The case selected for today.
        case current(DailyCaseWidgetData)
        /// A case selected for an earlier day; the app hasn't run since.
        case outdated(DailyCaseWidgetData)
    }

    static let payloadKey = "casewise.widget.caseOfTheDay"

    private let defaults: UserDefaults?

    init(defaults: UserDefaults? = CaseWiseAppGroup.sharedDefaults) {
        self.defaults = defaults
    }

    var isAvailable: Bool { defaults != nil }

    /// The stored case, or `nil` when it is missing or invalid.
    func read() -> DailyCaseWidgetData? {
        guard let data = defaults?.data(forKey: Self.payloadKey),
              let decoded = try? JSONDecoder().decode(DailyCaseWidgetData.self, from: data),
              decoded.isValid else { return nil }
        return decoded
    }

    func snapshot(now: Date = .now, calendar: Calendar = .current) -> Snapshot {
        guard defaults?.data(forKey: Self.payloadKey) != nil else { return .missing }
        guard let stored = read() else { return .invalid }
        return stored.isSelected(forDayContaining: now, calendar: calendar) ? .current(stored) : .outdated(stored)
    }

    /// Saves `value`. Returns `true` when it differs from what was stored, i.e. when the widget
    /// timeline needs reloading.
    @discardableResult
    func write(_ value: DailyCaseWidgetData) throws -> Bool {
        guard let defaults else { throw DailyCaseWidgetStoreError.appGroupUnavailable }
        guard read() != value else { return false }
        defaults.set(try JSONEncoder().encode(value), forKey: Self.payloadKey)
        return true
    }

    func clear() {
        defaults?.removeObject(forKey: Self.payloadKey)
    }
}

nonisolated enum DailyCaseWidgetStoreError: LocalizedError {
    case appGroupUnavailable

    var errorDescription: String? {
        "The shared App Group ‘\(CaseWiseAppGroup.identifier)’ is unavailable. Check the App Groups capability of both targets."
    }
}

/// `casewise://case/<caseID>` links that open a case study in the app.
nonisolated enum CaseWiseDeepLink {
    static let scheme = "casewise"
    static let caseHost = "case"

    static func caseURL(for caseID: String) -> URL? {
        guard isWellFormed(caseID) else { return nil }
        var components = URLComponents()
        components.scheme = scheme
        components.host = caseHost
        components.path = "/" + caseID
        components.queryItems = [URLQueryItem(name: "source", value: "widget")]
        return components.url
    }

    /// Whether `url` uses the CaseWise scheme at all (handled or rejected by the app).
    static func isCaseWiseURL(_ url: URL) -> Bool {
        url.scheme?.lowercased() == scheme
    }

    /// The case ID in a `casewise://case/<caseID>` link, or `nil` when the link is malformed.
    static func caseID(from url: URL) -> String? {
        guard isCaseWiseURL(url),
              url.host()?.lowercased() == caseHost else { return nil }
        let parts = url.path(percentEncoded: false).split(separator: "/").map(String.init)
        guard parts.count == 1, let caseID = parts.first, isWellFormed(caseID) else { return nil }
        return caseID
    }

    /// Case IDs are short ASCII identifiers such as "case013".
    private static func isWellFormed(_ caseID: String) -> Bool {
        let allowed = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "-_."))
        return (1...128).contains(caseID.count)
            && caseID.unicodeScalars.allSatisfy { $0.isASCII && allowed.contains($0) }
    }
}
