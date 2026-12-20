import Foundation

/// Adapts a verified `LegalCase` to the widget's lightweight record. Values are copied from the
/// record or shortened from it; nothing is generated.
extension DailyCaseWidgetData {
    /// Returns `nil` for records without an official court name or source URL, which the
    /// Case of the Day never shows.
    nonisolated init?(legalCase: LegalCase, selectedDate: Date, publishedAt: Date? = nil) {
        guard let court = legalCase.court?.trimmingCharacters(in: .whitespacesAndNewlines), !court.isEmpty,
              legalCase.officialSourceURL != nil else { return nil }
        self.init(
            caseID: legalCase.id,
            title: legalCase.title,
            shortTitle: Self.abbreviatedTitle(from: legalCase.title),
            courtName: court,
            courtShortName: Self.abbreviatedCourtName(from: court),
            courtType: legalCase.resolvedCourtType?.rawValue,
            judgmentDate: legalCase.judgmentDateValue,
            judgmentYear: legalCase.judgmentDateValue.map(Self.utcYear(of:)) ?? legalCase.year,
            publishedAt: publishedAt,
            shortSummary: legalCase.summary.flatMap { Self.summaryExcerpt(from: $0) },
            legalTopic: legalCase.legalTopics?.first(where: { !$0.isEmpty }) ?? legalCase.displayCategory,
            citation: legalCase.allCitations.first,
            sourceURL: legalCase.sourceURL,
            selectedDate: selectedDate
        )
    }

    /// "Selvi @ Saroja v. The State of Tamilnadu, Rep. by the Inspector …" → "Selvi @ Saroja v. The State of Tamilnadu";
    /// "The State of Punjab v. Gurmit Singh & Ors." → "The State of Punjab v. Gurmit Singh".
    nonisolated static func abbreviatedTitle(from title: String) -> String {
        var result = title
        for suffix in [" & Ors.", " and Ors.", " & Anr.", " and Anr.", " & Others", " and Others"] {
            result = result.replacingOccurrences(of: suffix, with: "", options: .caseInsensitive)
        }
        if let separator = result.range(of: " v. ") {
            var respondent = String(result[separator.upperBound...])
            if let cut = respondent.range(of: " rep. by ", options: .caseInsensitive) {
                respondent = String(respondent[..<cut.lowerBound])
            }
            if let comma = respondent.firstIndex(of: ",") {
                respondent = String(respondent[..<comma])
            }
            result = String(result[..<separator.upperBound]) + respondent
        }
        let trimmed = result.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? title : trimmed
    }

    /// "High Court of Judicature at Madras" → "Madras High Court"; "High Court of Delhi" → "Delhi High Court".
    nonisolated static func abbreviatedCourtName(from court: String) -> String {
        for prefix in ["High Court of Judicature at ", "High Court of "] where court.hasPrefix(prefix) {
            let place = court.dropFirst(prefix.count).trimmingCharacters(in: .whitespaces)
            if !place.isEmpty { return "\(place) High Court" }
        }
        return court
    }

    /// The first sentence of the summary, plus the next when the first is very short.
    nonisolated static func summaryExcerpt(from summary: String, maxLength: Int = 280) -> String? {
        let text = summary.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return nil }
        var sentences: [String] = []
        text.enumerateSubstrings(in: text.startIndex..., options: .bySentences) { sentence, _, _, stop in
            if let sentence = sentence?.trimmingCharacters(in: .whitespacesAndNewlines), !sentence.isEmpty {
                sentences.append(sentence)
            }
            if sentences.joined(separator: " ").count >= 80 { stop = true }
        }
        let joined = sentences.isEmpty ? text : sentences.joined(separator: " ")
        guard joined.count > maxLength else { return joined }
        let prefix = joined.prefix(maxLength)
        let wordEnd = prefix.lastIndex(of: " ") ?? prefix.endIndex
        return String(prefix[..<wordEnd]) + "…"
    }

    /// Judgment dates are parsed at UTC midnight, so read the year in UTC too.
    private nonisolated static func utcYear(of date: Date) -> Int {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .gmt
        return calendar.component(.year, from: date)
    }
}
