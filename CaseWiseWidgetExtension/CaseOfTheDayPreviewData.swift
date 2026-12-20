import Foundation

/// Gallery and Xcode-preview content only — never shown as a real Case of the Day.
///
/// Copied from case013 in the bundled library (Data/Cases.json): Selvi @ Saroja v. The State of
/// Tamilnadu, Madras High Court, 21 April 2026. Short fields use the app's adapter rules.
enum CaseOfTheDayPreviewData {
    static let sample = DailyCaseWidgetData(
        caseID: "case013",
        title: "Selvi @ Saroja v. The State of Tamilnadu, Rep. by the Inspector of Police, Kovilpatti East Police Station",
        shortTitle: "Selvi @ Saroja v. The State of Tamilnadu",
        courtName: "High Court of Judicature at Madras",
        courtShortName: "Madras High Court",
        courtType: "High Court",
        judgmentDate: judgmentDate,
        judgmentYear: 2026,
        publishedAt: nil,
        shortSummary: "In a long-pending theft trial, the Magistrate allowed the prosecution to recall the Investigating Officer under section 311 CrPC to mark an omitted portion of the accused's confession said to have led to recovery.",
        legalTopic: "Recall of witness",
        citation: nil,
        sourceURL: "https://www.mhc.tn.gov.in/judis",
        selectedDate: Calendar.current.startOfDay(for: .now)
    )

    private static var judgmentDate: Date? {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .gmt
        return calendar.date(from: DateComponents(year: 2026, month: 4, day: 21))
    }
}
