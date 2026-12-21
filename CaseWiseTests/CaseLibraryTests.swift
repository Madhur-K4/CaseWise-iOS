import Foundation
import Testing
@testable import com_srmist_casewise

/// Builds a case from JSON so tests exercise real decoding. Only test-local values are used.
private func makeCase(_ fields: [String: Any]) throws -> LegalCase {
    var record: [String: Any] = [
        "id": "test-case", "title": "A v. B", "year": 2020, "topic": "Criminal Law",
        "facts": "Facts.", "legalIssue": "Issue.", "judgment": "Judgment.", "legalPrinciple": "Principle.",
        "sourceURL": "https://example.gov.in/judgment.pdf",
    ]
    record.merge(fields) { _, new in new }
    let data = try JSONSerialization.data(withJSONObject: record)
    return try JSONDecoder().decode(LegalCase.self, from: data)
}

@MainActor
@Suite("Case catalogue, model and validation")
struct CaseCatalogueTests {
    @Test("Bundled Cases.json decodes and passes validation unchanged")
    func bundledCatalogue() throws {
        let cases = try CaseRepository.loadCases()
        #expect(cases.count == 13)
        #expect(cases.filter { $0.resolvedCourtType == .supremeCourt }.count == 10)
        #expect(cases.filter { $0.resolvedCourtType == .highCourt }.count == 3)
        #expect(cases.allSatisfy { $0.officialSourceURL != nil })
        #expect(cases.allSatisfy { $0.judgmentDateValue != nil })

        let nanavati = try #require(cases.first { $0.id == "case001" })
        #expect(nanavati.allCitations == ["1962 AIR 605", "1962 SCR Supp. (1) 567"])
        #expect(nanavati.courtBadgeText == "Supreme Court")
        let punnayya = try #require(cases.first { $0.id == "case002" })
        #expect(punnayya.allCitations.count == 3)
    }

    @Test("Every bundled quiz refers to an existing case and has a valid answer")
    func quizRelationships() throws {
        let caseIDs = Set(try CaseRepository.loadCases().map(\.id))
        let questions = try CaseRepository.loadQuizQuestions()
        #expect(questions.count == 70)
        #expect(Set(questions.map(\.caseID)) == caseIDs) // every case has practice questions
        #expect(questions.allSatisfy { caseIDs.contains($0.caseID) })
        #expect(questions.allSatisfy { $0.options.indices.contains($0.correctAnswerIndex) })
    }

    private func makeQuestion(_ fields: [String: any Sendable] = [:]) throws -> QuizQuestion {
        var record: [String: any Sendable] = [
            "id": "q1", "caseID": "case001", "question": "Q?",
            "options": ["A", "B"], "correctAnswerIndex": 0, "explanation": "Because.",
        ]
        record.merge(fields) { _, new in new }
        return try JSONDecoder().decode(QuizQuestion.self, from: JSONSerialization.data(withJSONObject: record))
    }

    @Test("Quiz questions without a hint or citation still decode and validate")
    func quizQuestionLegacyFieldsOptional() throws {
        let question = try makeQuestion()
        #expect(question.hint == nil && question.citation == nil)
        try CaseRepository.validate([question], caseIDs: ["case001"])
    }

    @Test("A quiz question can carry a hint and a citation into the source judgment")
    func quizQuestionHintAndCitation() throws {
        let question = try makeQuestion(["hint": "Think about intent.", "citation": "Para 12 of the judgment."])
        #expect(question.hint == "Think about intent.")
        #expect(question.citation == "Para 12 of the judgment.")
        try CaseRepository.validate([question], caseIDs: ["case001"])
    }

    @Test("Validation rejects blank hint/citation text and dangling case references",
          arguments: [["hint": " "], ["citation": ""], ["caseID": "missing-case"]] as [[String: any Sendable]])
    func quizQuestionValidationRejects(_ fields: [String: any Sendable]) throws {
        let question = try makeQuestion(fields)
        #expect(throws: RepositoryError.self) { try CaseRepository.validate([question], caseIDs: ["case001"]) }
    }

    @Test("Records written before the new fields still decode")
    func legacyRecordDecodes() throws {
        let item = try makeCase([:])
        #expect(item.court == nil && item.courtType == nil && item.citations == nil && item.legalTopics == nil)
        #expect(item.resolvedCourtType == nil)
        #expect(item.allCitations.isEmpty)
        #expect(item.courtBadgeText == "Court unavailable")
        try CaseRepository.validate([item])
    }

    @Test("Each High Court keeps its own identity")
    func highCourtIdentities() throws {
        let bombay = try makeCase(["id": "hc1", "court": "High Court of Judicature at Bombay"])
        let delhi = try makeCase(["id": "hc2", "court": "High Court of Delhi", "courtType": "High Court"])
        #expect(bombay.resolvedCourtType == .highCourt)
        #expect(delhi.resolvedCourtType == .highCourt)
        #expect(bombay.courtBadgeText == "High Court of Judicature at Bombay")
        #expect(CaseLibraryQuery.highCourtNames(in: [bombay, delhi]) == ["High Court of Delhi", "High Court of Judicature at Bombay"])

        let onlyDelhi = CaseLibraryQuery(filter: .highCourt, highCourtName: "High Court of Delhi").apply(to: [bombay, delhi])
        #expect(onlyDelhi.map(\.id) == ["hc2"])
        #expect(CaseLibraryQuery(filter: .highCourt).apply(to: [bombay, delhi]).count == 2)
    }

    @Test("Explicit citations list takes precedence over the joined citation")
    func citationsList() throws {
        let item = try makeCase(["citation": "ignored", "citations": ["(2018) 10 SCC 1", "AIR 2018 SC 4321"]])
        #expect(item.allCitations == ["(2018) 10 SCC 1", "AIR 2018 SC 4321"])
    }

    @Test("Validation rejects unverifiable or inconsistent records", arguments: [
        ["sourceURL": "http://example.gov.in/j.pdf"],
        ["sourceURL": "not a url"],
        ["judgmentDate": "2020-01-05"],
        ["court": "High Court of Delhi", "courtType": "Supreme Court"],
        ["courtType": "High Court"],
        ["caseStatus": "Probably closed"],
        ["citations": ["AIR 2018 SC 1", " "]],
        ["facts": "  "],
        ["year": 3020],
    ] as [[String: any Sendable]])
    func validationRejects(_ fields: [String: any Sendable]) throws {
        let item = try makeCase(fields)
        #expect(throws: RepositoryError.self) { try CaseRepository.validate([item]) }
    }

    @Test("A complete High Court record passes validation")
    func validHighCourtRecord() throws {
        let item = try makeCase([
            "court": "High Court of Judicature at Madras", "courtType": "High Court",
            "judgmentDate": "5 January 2020", "caseStatus": "Closed",
            "citations": ["2020 SCC OnLine Mad 1"], "legalTopics": ["Bail"],
        ])
        try CaseRepository.validate([item])
    }
}

@MainActor
@Suite("Unified case library filters")
struct CaseLibraryFilterTests {
    /// The two original records plus a fictional High Court case, so filter results stay fixed
    /// as the bundled catalogue grows.
    private func catalogue() throws -> [LegalCase] {
        try CaseRepository.loadCases().filter { ["case001", "case002"].contains($0.id) } + [
            makeCase(["id": "hc-open", "title": "X v. Union of India", "court": "High Court of Delhi",
                      "judgmentDate": "3 March 2021", "caseStatus": "Pending", "legalTopics": ["Anticipatory bail"]]),
        ]
    }

    @Test("One case can appear under several filters of the same collection")
    func sharedCollection() throws {
        let cases = try catalogue()
        let syllabusIDs: Set<String> = ["case002"]
        func ids(_ filter: CaseLibraryFilter) -> Set<String> {
            Set(CaseLibraryQuery(filter: filter, syllabusCaseIDs: syllabusIDs).apply(to: cases).map(\.id))
        }
        #expect(ids(.all) == ["case001", "case002", "hc-open"])
        #expect(ids(.supremeCourt) == ["case001", "case002"])
        #expect(ids(.highCourt) == ["hc-open"])
        #expect(ids(.syllabus) == ["case002"])
        #expect(ids(.closed) == ["case001", "case002"])
    }

    @Test("Syllabus filter is empty until cases are mapped")
    func syllabusRequiresMapping() throws {
        #expect(CaseLibraryQuery(filter: .syllabus).apply(to: try catalogue()).isEmpty)
    }

    @Test("Search covers titles and parties, citations, legal topics and statutes",
          arguments: [("Punnayya", "case002"), ("1962 AIR 605", "case001"), ("section 105", "case001"),
                      ("Anticipatory bail", "hc-open"), ("Union of India", "hc-open")])
    func search(query: String, expectedID: String) throws {
        let results = CaseLibraryQuery(searchText: query).apply(to: try catalogue())
        #expect(results.map(\.id) == [expectedID])
    }

    @Test("Search covers lawyers and judges in the bundled catalogue",
          arguments: [("Indira Jaisingh", "case007"), ("Ravichandran", "case012"),
                      ("Bhupesh Narula", "case010"), ("Sanjiv Khanna", "case010"), ("Victoria Gowri", "case013")])
    func searchCounselAndJudges(query: String, expectedID: String) throws {
        let results = CaseLibraryQuery(searchText: query).apply(to: try CaseRepository.loadCases())
        #expect(results.map(\.id) == [expectedID])
    }

    @Test("Most recent sorts by judgment date")
    func sorting() throws {
        let newest = CaseLibraryQuery(newestFirst: true).apply(to: try catalogue()).map(\.id)
        #expect(newest == ["hc-open", "case002", "case001"])
        let oldest = CaseLibraryQuery(newestFirst: false).apply(to: try catalogue()).map(\.id)
        #expect(oldest == ["case001", "case002", "hc-open"])
    }
}

@MainActor
@Suite("Syllabus-to-case mappings and completion")
struct CaseMappingTests {
    private let defaults: UserDefaults
    private let directory: URL

    init() throws {
        let suite = "casewise.mapping.tests.\(UUID().uuidString)"
        defaults = try #require(UserDefaults(suiteName: suite))
        directory = URL.temporaryDirectory.appending(path: suite, directoryHint: .isDirectory)
    }

    /// Hand-made mapping tests turn automatic mapping off with an empty catalogue.
    private func storeWithSyllabus(_ syllabus: Syllabus = .sample(),
                                   catalogue: @escaping () -> [LegalCase] = { [] }) async throws -> SyllabusStore {
        let store = SyllabusStore(defaults: defaults, directory: directory, catalogue: catalogue)
        try await store.save(syllabus, original: .sample())
        return store
    }

    @Test("Mapping a case links Subject → Unit → Topic → Case and persists per syllabus")
    func mapAndReload() async throws {
        let store = try await storeWithSyllabus()
        let location = try #require(store.syllabus?.topicLocations.first)
        #expect(store.mappedCaseIDs.isEmpty)

        store.mapCase("case001", to: location)
        store.mapCase("case001", to: location) // idempotent
        store.mapCase("case002", to: location)

        #expect(store.caseIDs(inTopic: location.topic.id) == ["case001", "case002"])
        #expect(store.caseIDs(inUnit: location.unit.id) == ["case001", "case002"])
        #expect(store.caseIDs(inSubject: location.subject.id) == ["case001", "case002"])
        #expect(store.topicLocations(forCase: "case001").map(\.topic.id) == [location.topic.id])

        let relaunched = SyllabusStore(defaults: defaults, directory: directory, catalogue: { [] })
        #expect(relaunched.mappedCaseIDs == ["case001", "case002"])

        relaunched.unmapCase("case002", from: location.topic.id)
        #expect(relaunched.mappedCaseIDs == ["case001"])
    }

    @Test("A case can belong to several topics, kept in syllabus order")
    func multipleTopics() async throws {
        var syllabus = Syllabus.sample()
        syllabus.semesters[0].subjects[0].units[0].topics.append(SyllabusTopic(title: "Second topic", subtopics: []))
        let store = try await storeWithSyllabus(syllabus)
        let locations = try #require(store.syllabus?.topicLocations)
        store.mapCase("case001", to: locations[1])
        store.mapCase("case001", to: locations[0])
        #expect(store.topicLocations(forCase: "case001").map(\.topic.title) == ["Concept", "Second topic"])
    }

    @Test("Replacing the syllabus keeps mappings only for identically worded topics")
    func replacementCarriesIdenticalTopics() async throws {
        let store = try await storeWithSyllabus()
        let location = try #require(store.syllabus?.topicLocations.first)
        store.mapCase("case001", to: location)

        // Same wording, new IDs: the reviewed mapping carries over.
        try await store.save(.sample(), original: .sample())
        let newLocation = try #require(store.syllabus?.topicLocations.first)
        #expect(newLocation.topic.id != location.topic.id)
        #expect(store.caseIDs(inTopic: newLocation.topic.id) == ["case001"])

        // Different wording: must be reviewed again.
        var different = Syllabus.sample()
        different.semesters[0].subjects[0].units[0].topics[0].title = "A different topic"
        try await store.save(different, original: .sample())
        #expect(store.mappedCaseIDs.isEmpty)
    }

    @Test("Without a catalogue, suggestions alone create no mappings")
    func suggestionsAreNotMappings() async throws {
        var syllabus = Syllabus.sample()
        syllabus.semesters[0].subjects[0].units[0].topics[0].title = "Murder and culpable homicide"
        let store = try await storeWithSyllabus(syllabus)
        let locations = store.syllabus?.topicLocations ?? []

        // Suggestions draw on a case's legalTopics; the bundled cases don't have any yet.
        let bundled = try #require(try CaseRepository.loadCases().first { $0.id == "case002" })
        #expect(CaseTopicSuggester.suggestions(for: bundled, in: locations).isEmpty)

        let withTopics = try makeCase(["legalTopics": ["Culpable homicide", "Murder"]])
        #expect(CaseTopicSuggester.suggestions(for: withTopics, in: locations).map(\.topic.title) == ["Murder and culpable homicide"])
        #expect(store.mappedCaseIDs.isEmpty)
    }

    @Test("Related legal concepts link bundled cases to differently worded syllabus topics")
    func conceptSuggestions() async throws {
        var syllabus = Syllabus.sample()
        syllabus.semesters[0].subjects[0].units[0].topics = [
            SyllabusTopic(title: "Arrest", subtopics: []),
            SyllabusTopic(title: "Sexual Offences", subtopics: []),
            SyllabusTopic(title: "Domestic Violence", subtopics: []),
            SyllabusTopic(title: "Relevancy of confessions; Protection of Witnesses", subtopics: []),
            SyllabusTopic(title: "Role of Community, Family and Individuals", subtopics: []),
        ]
        let store = try await storeWithSyllabus(syllabus)
        let locations = store.syllabus?.topicLocations ?? []
        let cases = Dictionary(uniqueKeysWithValues: try CaseRepository.loadCases().map { ($0.id, $0) })
        func best(_ id: String) throws -> String? {
            CaseTopicSuggester.bestMatch(for: try #require(cases[id]), in: locations)?.location.topic.title
        }
        #expect(try best("case011") == "Arrest")            // Arnesh Kumar
        #expect(try best("case006") == "Sexual Offences")   // Tuka Ram
        #expect(try best("case009") == "Domestic Violence") // Sushil Kumar Sharma
        #expect(try best("case013") == "Relevancy of confessions; Protection of Witnesses") // Selvi
        #expect(try best("case012") == nil)                 // one shared word ("family") is not enough
        #expect(store.mappedCaseIDs.isEmpty)
    }

    @Test("Bundled cases are mapped to related syllabus topics automatically")
    func automaticMapping() async throws {
        var syllabus = Syllabus.sample()
        syllabus.semesters[0].subjects[0].units[0].topics = [
            SyllabusTopic(title: "Arrest", subtopics: []),
            SyllabusTopic(title: "Sexual Offences", subtopics: []),
            SyllabusTopic(title: "Domestic Violence", subtopics: []),
        ]
        let store = try await storeWithSyllabus(syllabus, catalogue: SyllabusStore.bundledCatalogue)
        let locations = try #require(store.syllabus?.topicLocations)
        let arrest = try #require(locations.first { $0.topic.title == "Arrest" })

        #expect(store.caseIDs(inTopic: arrest.topic.id).contains("case011"))   // Arnesh Kumar
        #expect(store.mappedCaseIDs.isSuperset(of: ["case011", "case006", "case009"]))
        #expect(store.caseMappings.isEmpty) // nothing was added by hand

        // Removing an automatic mapping keeps it removed after a relaunch.
        store.unmapCase("case011", from: arrest.topic.id)
        #expect(!store.isCase("case011", mappedTo: arrest.topic.id))
        let relaunched = SyllabusStore(defaults: defaults, directory: directory, catalogue: SyllabusStore.bundledCatalogue)
        #expect(!relaunched.isCase("case011", mappedTo: arrest.topic.id))
        relaunched.mapCase("case011", to: arrest)
        #expect(relaunched.isCase("case011", mappedTo: arrest.topic.id))
    }

    @Test("Topic, unit and subject completion comes from completed cases, not court status")
    func completion() async throws {
        let progress = ProgressStore(defaults: defaults)
        let store = try await storeWithSyllabus()
        let location = try #require(store.syllabus?.topicLocations.first)

        #expect(!progress.completion(ofMappedCases: store.caseIDs(inTopic: location.topic.id)).hasMappedCases)

        store.mapCase("case001", to: location)
        store.mapCase("case002", to: location)
        // Both cases are "Closed" in court, yet nothing is complete for the student yet.
        var topic = progress.completion(ofMappedCases: store.caseIDs(inTopic: location.topic.id))
        #expect(topic == SyllabusCompletion(completedCases: 0, mappedCases: 2))

        progress.markCaseCompleted("case001")
        topic = progress.completion(ofMappedCases: store.caseIDs(inTopic: location.topic.id))
        #expect(topic.fraction == 0.5 && !topic.isComplete)

        progress.markCaseCompleted("case002")
        #expect(progress.completion(ofMappedCases: store.caseIDs(inUnit: location.unit.id)).isComplete)
        #expect(progress.completion(ofMappedCases: store.caseIDs(inSubject: location.subject.id)).isComplete)
    }
}

@MainActor
@Suite("Learning streak")
struct StreakTests {
    private func freshStore() throws -> ProgressStore {
        let defaults = try #require(UserDefaults(suiteName: "casewise.streak.tests.\(UUID().uuidString)"))
        return ProgressStore(defaults: defaults)
    }

    @Test("Browsing or study time alone doesn't start a streak")
    func studyTimeDoesNotCount() async throws {
        let progress = try freshStore()
        progress.beginStudySession(category: "Case Analysis & Summaries")
        try await Task.sleep(for: .milliseconds(1100))
        progress.endStudySession()
        #expect(!progress.todayStudySecondsByCategory.isEmpty)
        #expect(progress.currentStreakDays == 0)
    }

    @Test("Reading a case study counts, including re-reading a completed case")
    func readingCounts() throws {
        let progress = try freshStore()
        progress.markCaseCompleted("case001")
        #expect(progress.currentStreakDays == 1)
        #expect(progress.caseReadDayKeys.count == 1)
        progress.markCaseCompleted("case001")
        #expect(progress.currentStreakDays == 1)
    }

    @Test("Completing a quiz counts")
    func quizCounts() throws {
        let progress = try freshStore()
        progress.recordQuizAttempt(quizID: "quiz", correctAnswers: 3, totalQuestions: 5)
        #expect(progress.currentStreakDays == 1)
    }
}
