import Foundation

/// A law-school subject, derived from the statutes a judgment applies. Every bundled case sits in
/// the broad "Criminal Law" category, so subjects are what tell the cases apart for filtering.
nonisolated enum LegalSubject: String, CaseIterable, Identifiable, Hashable, Sendable {
    case penalCode = "Penal Code"
    case criminalProcedure = "Criminal Procedure"
    case evidence = "Evidence"
    case constitutional = "Constitutional Law"

    var id: String { rawValue }

    var symbol: String {
        switch self {
        case .penalCode: "scalemass"
        case .criminalProcedure: "list.bullet.clipboard"
        case .evidence: "magnifyingglass"
        case .constitutional: "building.columns"
        }
    }

    /// The statutes that make up the subject, old and new codes alike.
    var statuteSummary: String {
        switch self {
        case .penalCode: "IPC · BNS"
        case .criminalProcedure: "CrPC · BNSS"
        case .evidence: "Evidence Act"
        case .constitutional: "Constitution of India"
        }
    }

    init?(statute: String) {
        let text = statute.lowercased()
        if text.contains("penal code") || text.contains("nyaya sanhita") {
            self = .penalCode
        } else if text.contains("criminal procedure") || text.contains("nagarik suraksha") {
            self = .criminalProcedure
        } else if text.contains("evidence act") || text.contains("sakshya") {
            self = .evidence
        } else if text.contains("constitution") {
            self = .constitutional
        } else {
            return nil
        }
    }
}

/// One statutory provision split into the Act and the part of it applied.
nonisolated struct StatuteReference: Hashable, Sendable {
    let act: String
    let provision: String?

    /// "Indian Penal Code, 1860, section 300, Exception 1" → act "Indian Penal Code, 1860",
    /// provision "section 300, Exception 1".
    init(_ text: String) {
        let markers = [", sections ", ", section ", ", articles ", ", article ", ", Articles ", ", Article "]
        if let range = markers.compactMap({ text.range(of: $0) }).min(by: { $0.lowerBound < $1.lowerBound }) {
            act = String(text[..<range.lowerBound])
            provision = String(text[range.lowerBound...].dropFirst(2))
        } else {
            act = text
            provision = nil
        }
    }

    /// The short name students use, e.g. "IPC" or "CrPC".
    var shortAct: String {
        let lowered = act.lowercased()
        let known: [(String, String)] = [
            ("indian penal code", "IPC"), ("code of criminal procedure", "CrPC"),
            ("indian evidence act", "Evidence Act"), ("constitution of india", "Constitution"),
            ("bharatiya nyaya sanhita", "BNS"), ("bharatiya nagarik suraksha sanhita", "BNSS"),
        ]
        return known.first { lowered.hasPrefix($0.0) }?.1 ?? act
    }

    /// Which generation of criminal law this Act belongs to, when it's one of the Acts the
    /// 2023 recodification replaced or introduced. `nil` for Acts outside that transition
    /// (e.g. the Constitution), so old and new codes are never conflated when testing on it.
    nonisolated var era: StatuteEra? {
        let lowered = act.lowercased()
        if lowered.contains("nyaya sanhita") || lowered.contains("nagarik suraksha sanhita") || lowered.contains("sakshya") {
            return .postBNS
        }
        if lowered.contains("penal code") || lowered.contains("criminal procedure") || lowered.contains("evidence act") {
            return .preBNS
        }
        return nil
    }
}

/// Distinguishes the pre-2023 criminal codes from the Bharatiya Nyaya Sanhita-era codes that
/// replaced them, so a question or comparison never conflates "the law as it reads today" with
/// "the law as it applied when the case was decided".
nonisolated enum StatuteEra: String, Sendable {
    case preBNS = "IPC / CrPC / Evidence Act era"
    case postBNS = "BNS / BNSS / BSA era"
}

extension LegalCase {
    /// Subjects in the order the judgment first cites them.
    nonisolated var subjects: [LegalSubject] {
        var result: [LegalSubject] = []
        for statute in relevantStatutes ?? [] {
            if let subject = LegalSubject(statute: statute), !result.contains(subject) { result.append(subject) }
        }
        return result
    }

    nonisolated var primarySubject: LegalSubject? { subjects.first }

    nonisolated var statuteReferences: [StatuteReference] { (relevantStatutes ?? []).map(StatuteReference.init) }
}

extension LegalCase {
    /// Whether the case sits in a broad category ("Criminal Law") or statute-based subject ("Penal Code").
    func belongs(toTopic name: String) -> Bool {
        displayCategory == name || topic == name || subjects.contains { $0.rawValue == name }
    }
}
