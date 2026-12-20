import Foundation
import Testing
@testable import com_srmist_casewise

/// A fixed in-memory source of real bundled cases, so tests control the candidate set.
private struct FixedSource: DailyCaseCandidateSource {
    var name = "Fixed"
    var cases: [DailyCaseCandidate]
    var error: Error?

    func candidates() async throws -> [DailyCaseCandidate] {
        if let error { throw error }
        return cases
    }
}

private struct SourceFailure: Error {}

private func isolatedDefaults() throws -> UserDefaults {
    try #require(UserDefaults(suiteName: "casewise.dailycase.tests.\(UUID().uuidString)"))
}

private var utcCalendar: Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "Asia/Kolkata") ?? .gmt
    return calendar
}

private func day(_ day: Int, hour: Int = 9) -> Date {
    utcCalendar.date(from: DateComponents(year: 2026, month: 11, day: day, hour: hour)) ?? .now
}

@MainActor
@Suite("Case of the Day selection")
struct DailyCaseServiceTests {
    let library: [DailyCaseCandidate]

    init() throws {
        library = try CaseRepository.loadCases().map { DailyCaseCandidate(legalCase: $0) }
    }

    private func service(_ defaults: UserDefaults, source: FixedSource? = nil,
                         latest: FixedSource? = nil) -> DailyCaseService {
        DailyCaseService(latestJudgments: latest, fallback: source ?? FixedSource(cases: library),
                         defaults: defaults, calendar: utcCalendar)
    }

    @Test("Keeps the same case for the whole local day")
    func stableWithinDay() async throws {
        let defaults = try isolatedDefaults()
        let morning = try await service(defaults).selectCase(now: day(16, hour: 0))
        let evening = try await service(defaults).selectCase(now: day(16, hour: 23))
        #expect(morning.legalCase.id == evening.legalCase.id)
        #expect(morning.widgetData.selectedDate == utcCalendar.startOfDay(for: day(16)))
    }

    @Test("Starts with the most recent judgment and never repeats within a rotation")
    func rotationWithoutRepeats() async throws {
        let defaults = try isolatedDefaults()
        let newest = try #require(library.max { $0.legalCase.sortDate < $1.legalCase.sortDate })
        var seen: [String] = []
        for offset in 0..<library.count {
            let now = utcCalendar.date(byAdding: .day, value: offset, to: day(1)) ?? .now
            seen.append(try await service(defaults).selectCase(now: now).legalCase.id)
        }
        #expect(seen.first == newest.legalCase.id)
        #expect(Set(seen).count == library.count)

        // The next rotation doesn't open with the case shown yesterday.
        let next = try await service(defaults).selectCase(
            now: utcCalendar.date(byAdding: .day, value: library.count, to: day(1)) ?? .now)
        #expect(next.legalCase.id != seen.last)
    }

    @Test("Prefers cases mapped to the student's syllabus")
    func syllabusPriority() async throws {
        let defaults = try isolatedDefaults()
        let oldest = try #require(library.min { $0.legalCase.sortDate < $1.legalCase.sortDate })
        let picked = try await service(defaults).selectCase(now: day(16), syllabusCaseIDs: [oldest.legalCase.id])
        #expect(picked.legalCase.id == oldest.legalCase.id)
    }

    @Test("Forcing a new selection moves to a different case the same day")
    func forcedRotation() async throws {
        let defaults = try isolatedDefaults()
        let first = try await service(defaults).selectCase(now: day(16))
        let second = try await service(defaults).selectCase(now: day(16), forceNewSelection: true)
        #expect(first.legalCase.id != second.legalCase.id)
        let kept = try await service(defaults).selectCase(now: day(16, hour: 20))
        #expect(kept.legalCase.id == second.legalCase.id)
    }

    @Test("Uses the latest-judgments feed when it returns cases, else the bundled library")
    func feedThenFallback() async throws {
        let feedCase = try #require(library.first { $0.legalCase.id == "case004" })
        let published = day(15)
        let feed = FixedSource(name: "Feed", cases: [DailyCaseCandidate(legalCase: feedCase.legalCase, publishedAt: published)])
        let fromFeed = try await service(try isolatedDefaults(), latest: feed).selectCase(now: day(16))
        #expect(fromFeed.legalCase.id == "case004")
        #expect(fromFeed.widgetData.publishedAt == published)
        #expect(fromFeed.sourceName == "Feed")

        let failing = FixedSource(name: "Feed", cases: [], error: SourceFailure())
        let fallback = try await service(try isolatedDefaults(), latest: failing).selectCase(now: day(16))
        #expect(fallback.sourceName == "Fixed")
    }

    @Test("Throws instead of inventing a case when nothing is eligible")
    func noCandidates() async throws {
        await #expect(throws: DailyCaseServiceError.noEligibleCases) {
            try await service(try isolatedDefaults(), source: FixedSource(cases: [])).selectCase(now: day(16))
        }
    }
}

@MainActor
@Suite("Case of the Day widget data")
struct DailyCaseWidgetDataTests {
    @Test("Adapter copies verified fields and derives short forms without inventing text")
    func adapter() throws {
        let cases = try CaseRepository.loadCases()
        let selvi = try #require(cases.first { $0.id == "case013" })
        let data = try #require(DailyCaseWidgetData(legalCase: selvi, selectedDate: day(16)))
        #expect(data.title == selvi.title)
        #expect(data.shortTitle == "Selvi @ Saroja v. The State of Tamilnadu")
        #expect(data.courtName == "High Court of Judicature at Madras")
        #expect(data.courtShortName == "Madras High Court")
        #expect(data.courtType == "High Court")
        #expect(data.judgmentYear == 2026)
        #expect(data.legalTopic == "Recall of witness")
        #expect(data.citation == nil)
        let summary = try #require(data.shortSummary)
        #expect(selvi.summary?.hasPrefix(summary) == true)

        let nanavati = try #require(cases.first { $0.id == "case001" })
        let nanavatiData = try #require(DailyCaseWidgetData(legalCase: nanavati, selectedDate: day(16)))
        #expect(nanavatiData.citation == "1962 AIR 605")
        #expect(nanavatiData.judgmentYear == 1961)
        #expect(nanavatiData.legalTopic == "Criminal Law")

        #expect(DailyCaseWidgetData.abbreviatedTitle(from: "The State of Punjab v. Gurmit Singh & Ors.") == "The State of Punjab v. Gurmit Singh")
        #expect(DailyCaseWidgetData.abbreviatedCourtName(from: "High Court of Delhi") == "Delhi High Court")
        #expect(DailyCaseWidgetData.abbreviatedCourtName(from: "Supreme Court of India") == "Supreme Court of India")
    }

    @Test("Shared store reports missing, invalid, current and outdated data")
    func storeStates() throws {
        let defaults = try isolatedDefaults()
        let store = DailyCaseWidgetStore(defaults: defaults)
        #expect(store.snapshot(now: day(16), calendar: utcCalendar) == .missing)

        defaults.set(Data("not json".utf8), forKey: DailyCaseWidgetStore.payloadKey)
        #expect(store.snapshot(now: day(16), calendar: utcCalendar) == .invalid)

        let legalCase = try #require(try CaseRepository.loadCase(id: "case012"))
        let data = try #require(DailyCaseWidgetData(legalCase: legalCase, selectedDate: utcCalendar.startOfDay(for: day(16))))
        #expect(try store.write(data))
        #expect(try store.write(data) == false, "Unchanged data must not trigger a reload")
        #expect(store.snapshot(now: day(16, hour: 22), calendar: utcCalendar) == .current(data))
        #expect(store.snapshot(now: day(17, hour: 0), calendar: utcCalendar) == .outdated(data))

        var otherVersion = data
        otherVersion.schemaVersion = 99
        defaults.set(try JSONEncoder().encode(otherVersion), forKey: DailyCaseWidgetStore.payloadKey)
        #expect(store.snapshot(now: day(16), calendar: utcCalendar) == .invalid)

        #expect(throws: DailyCaseWidgetStoreError.self) { try DailyCaseWidgetStore(defaults: nil).write(data) }
    }

    @Test("Controller saves today's case and requests one reload per change")
    func controllerReloads() async throws {
        let defaults = try isolatedDefaults()
        var reloads: [String] = []
        let library = try CaseRepository.loadCases().map { DailyCaseCandidate(legalCase: $0) }
        let controller = DailyCaseController(
            service: DailyCaseService(fallback: FixedSource(cases: library), defaults: defaults, calendar: utcCalendar),
            widgetStore: DailyCaseWidgetStore(defaults: defaults),
            reloadWidgetTimelines: { reloads.append($0) }
        )
        await controller.refresh(syllabusCaseIDs: [], now: day(16))
        await controller.refresh(syllabusCaseIDs: [], now: day(16, hour: 18))
        #expect(reloads == ["CaseOfTheDayWidget"])
        let first = try #require(controller.today)
        #expect(DailyCaseWidgetStore(defaults: defaults).read() == first)

        await controller.refresh(syllabusCaseIDs: [], now: day(17))
        #expect(reloads.count == 2)
        #expect(controller.today?.caseID != first.caseID)
    }
}

@MainActor
@Suite("Widget deep links")
struct CaseWiseDeepLinkTests {
    @Test("Round-trips case IDs and rejects malformed links")
    func parsing() throws {
        let url = try #require(CaseWiseDeepLink.caseURL(for: "case013"))
        #expect(url.absoluteString == "casewise://case/case013?source=widget")
        #expect(CaseWiseDeepLink.caseID(from: url) == "case013")
        #expect(CaseWiseDeepLink.caseID(from: try #require(URL(string: "casewise://case/"))) == nil)
        #expect(CaseWiseDeepLink.caseID(from: try #require(URL(string: "casewise://quiz/case013"))) == nil)
        #expect(CaseWiseDeepLink.caseID(from: try #require(URL(string: "casewise://case/a/b"))) == nil)
        #expect(CaseWiseDeepLink.caseID(from: try #require(URL(string: "https://case/case013"))) == nil)
        #expect(CaseWiseDeepLink.caseURL(for: "../etc") == nil)
    }

    @Test("Router opens known cases and reports missing or invalid ones")
    func router() throws {
        let router = CaseDeepLinkRouter()
        #expect(router.handle(try #require(URL(string: "casewise://case/case002"))))
        #expect(router.presentedCase?.id == "case002")
        #expect(router.failureMessage == nil)

        router.presentedCase = nil
        router.handle(try #require(URL(string: "casewise://case/case999")))
        #expect(router.presentedCase == nil)
        #expect(router.failureMessage == "This case is no longer in your CaseWise library.")

        router.handle(try #require(URL(string: "casewise://case/")))
        #expect(router.failureMessage == "This link doesn't point to a case in CaseWise.")

        #expect(router.handle(try #require(URL(string: "https://example.com"))) == false)
    }
}
