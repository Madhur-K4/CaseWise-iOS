import Foundation
import Observation
import OSLog
import WidgetKit

/// Connects `DailyCaseService` to the app lifecycle: selects today's case, saves it to the
/// App Group for the widget and asks WidgetKit to reload when the case changes.
@MainActor
@Observable
final class DailyCaseController {
    /// Today's case, shared by the Home deck and the widget.
    private(set) var today: DailyCaseWidgetData?
    private(set) var todayCase: LegalCase?
    private(set) var errorMessage: String?

    @ObservationIgnored private let service: DailyCaseService
    @ObservationIgnored private let widgetStore: DailyCaseWidgetStore
    @ObservationIgnored private let reloadWidgetTimelines: (String) -> Void
    @ObservationIgnored private let logger = Logger(subsystem: "com.Arnav.com-srmist-casewise", category: "CaseOfTheDay")
    @ObservationIgnored private var isRefreshing = false

    init(service: DailyCaseService = DailyCaseService(),
         widgetStore: DailyCaseWidgetStore = DailyCaseWidgetStore(),
         reloadWidgetTimelines: @escaping (String) -> Void = { WidgetCenter.shared.reloadTimelines(ofKind: $0) }) {
        self.service = service
        self.widgetStore = widgetStore
        self.reloadWidgetTimelines = reloadWidgetTimelines
        // Show the cached case straight away; `refresh` confirms or replaces it.
        if let cached = widgetStore.read(), cached.isSelected(forDayContaining: .now) {
            today = cached
        }
    }

    /// Selects (or keeps) today's case and updates the widget when it changed.
    func refresh(syllabusCaseIDs: Set<String>, now: Date = .now, forceNewSelection: Bool = false) async {
        guard !isRefreshing else { return }
        isRefreshing = true
        defer { isRefreshing = false }
        do {
            let selection = try await service.selectCase(now: now, syllabusCaseIDs: syllabusCaseIDs,
                                                         forceNewSelection: forceNewSelection)
            today = selection.widgetData
            todayCase = selection.legalCase
            errorMessage = nil
            publishToWidget(selection.widgetData)
        } catch {
            errorMessage = error.localizedDescription
            logger.error("Case of the Day unavailable: \(error.localizedDescription, privacy: .public)")
        }
    }

    private func publishToWidget(_ data: DailyCaseWidgetData) {
        do {
            if try widgetStore.write(data) {
                reloadWidgetTimelines(CaseOfTheDayWidgetKind.kind)
                logger.notice("Saved \(data.caseID, privacy: .public) to the App Group; requested widget timeline reload for \(CaseOfTheDayWidgetKind.kind, privacy: .public)")
            } else {
                logger.info("Widget already shows \(data.caseID, privacy: .public); no reload needed")
            }
        } catch {
            logger.error("Couldn't save the widget case: \(error.localizedDescription, privacy: .public)")
        }
    }
}
