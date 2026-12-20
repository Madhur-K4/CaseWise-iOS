import SwiftUI
import WidgetKit

/// One rendering of the widget.
struct CaseOfTheDayEntry: TimelineEntry, Sendable {
    enum Content: Equatable, Sendable {
        /// A case saved by the app. `isCurrent` is false once its day has passed.
        case selected(DailyCaseWidgetData, isCurrent: Bool)
        /// Sample content for the gallery and redacted placeholders.
        case sample(DailyCaseWidgetData)
        /// Nothing usable is cached yet.
        case unavailable
    }

    let date: Date
    let content: Content
}

/// Reads the case the app cached in the App Group. It never selects, downloads or analyses
/// cases itself; the app reloads this timeline when it saves a different case.
struct CaseOfTheDayProvider: TimelineProvider {
    var store = DailyCaseWidgetStore()

    func placeholder(in context: Context) -> CaseOfTheDayEntry {
        CaseOfTheDayEntry(date: .now, content: .sample(CaseOfTheDayPreviewData.sample))
    }

    func getSnapshot(in context: Context, completion: @escaping (CaseOfTheDayEntry) -> Void) {
        let now = Date.now
        switch store.snapshot(now: now) {
        case .current(let data):
            completion(CaseOfTheDayEntry(date: now, content: .selected(data, isCurrent: true)))
        case .outdated(let data):
            completion(CaseOfTheDayEntry(date: now, content: .selected(data, isCurrent: false)))
        case .missing, .invalid:
            // The gallery shows a sample until the app has chosen a case.
            completion(CaseOfTheDayEntry(date: now, content: context.isPreview
                                         ? .sample(CaseOfTheDayPreviewData.sample) : .unavailable))
        }
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<CaseOfTheDayEntry>) -> Void) {
        let now = Date.now
        let calendar = Calendar.current
        let nextMidnight = calendar.nextDate(after: now, matching: DateComponents(hour: 0, minute: 0, second: 0),
                                             matchingPolicy: .nextTime)
            ?? calendar.startOfDay(for: now).addingTimeInterval(86_400)

        let entries: [CaseOfTheDayEntry]
        switch store.snapshot(now: now, calendar: calendar) {
        case .current(let data):
            // At midnight the case becomes yesterday's, until the app selects the next one.
            entries = [
                CaseOfTheDayEntry(date: now, content: .selected(data, isCurrent: true)),
                CaseOfTheDayEntry(date: nextMidnight, content: .selected(data, isCurrent: false)),
            ]
        case .outdated(let data):
            entries = [CaseOfTheDayEntry(date: now, content: .selected(data, isCurrent: false))]
        case .missing, .invalid:
            entries = [CaseOfTheDayEntry(date: now, content: .unavailable)]
        }
        // Ask again around the next local midnight; WidgetKit decides the exact time.
        completion(Timeline(entries: entries, policy: .after(nextMidnight)))
    }
}

struct CaseOfTheDayWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: CaseOfTheDayWidgetKind.kind, provider: CaseOfTheDayProvider()) { entry in
            CaseOfTheDayWidgetView(entry: entry)
        }
        .configurationDisplayName("Case of the Day")
        .description("A verified judgment to read each day, chosen from your CaseWise library.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

@main
struct CaseWiseWidgetBundle: WidgetBundle {
    var body: some Widget {
        CaseOfTheDayWidget()
    }
}

// MARK: - Previews

#Preview("Small", as: .systemSmall) {
    CaseOfTheDayWidget()
} timeline: {
    CaseOfTheDayEntry(date: .now, content: .selected(CaseOfTheDayPreviewData.sample, isCurrent: true))
    CaseOfTheDayEntry(date: .now, content: .selected(CaseOfTheDayPreviewData.sample, isCurrent: false))
    CaseOfTheDayEntry(date: .now, content: .unavailable)
}

#Preview("Medium", as: .systemMedium) {
    CaseOfTheDayWidget()
} timeline: {
    CaseOfTheDayEntry(date: .now, content: .selected(CaseOfTheDayPreviewData.sample, isCurrent: true))
    CaseOfTheDayEntry(date: .now, content: .selected(CaseOfTheDayPreviewData.sample, isCurrent: false))
    CaseOfTheDayEntry(date: .now, content: .unavailable)
}
