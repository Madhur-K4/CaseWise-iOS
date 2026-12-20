import Foundation
import Observation

/// Owns the saved syllabus, the original document and the onboarding flag.
///
/// Storage is independent of `ProgressStore`: replacing a syllabus never touches bookmarks,
/// quiz history, streaks or study time, and resetting progress never removes the syllabus.
@MainActor
@Observable
final class SyllabusStore {
    private(set) var syllabus: Syllabus?
    private(set) var hasCompletedOnboarding: Bool
    /// Set when a saved syllabus exists but couldn't be decoded.
    private(set) var loadError: String?
    /// Case-to-topic mappings the student added by hand for the current syllabus.
    private(set) var caseMappings: [CaseTopicMapping] = []
    /// Mappings created automatically from the case catalogue: every case is linked to the
    /// syllabus topics its legal topics and statutes relate to, without the student's input.
    private(set) var automaticMappings: [CaseTopicMapping] = []
    /// Automatic mappings the student removed (mapping IDs), so they stay removed.
    private var dismissedAutomaticIDs: Set<String>
    /// Set when mappings couldn't be read or written.
    private(set) var mappingError: String?

    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let storage: SyllabusFileStorage
    @ObservationIgnored private let catalogue: () -> [LegalCase]

    static let onboardingCompletedKey = "casewise.syllabus.onboardingCompleted"
    static let dismissedAutomaticKey = "casewise.syllabus.dismissedAutomaticMappings"

    /// The bundled case library, used for automatic mapping.
    static let bundledCatalogue: () -> [LegalCase] = { (try? CaseRepository.loadCases()) ?? [] }

    /// First-time users without a saved syllabus see onboarding; everyone else goes Home.
    var needsOnboarding: Bool { !hasCompletedOnboarding && syllabus == nil }

    var originalDocumentURL: URL? {
        syllabus?.source.storedFileName.map(storage.originalURL(named:))
    }

    /// - Parameter catalogue: Cases to map automatically to the syllabus. Pass `{ [] }` to
    ///   turn automatic mapping off (tests of hand-made mappings do this).
    init(defaults: UserDefaults = .standard, directory: URL? = nil,
         catalogue: @escaping () -> [LegalCase] = SyllabusStore.bundledCatalogue) {
        self.defaults = defaults
        self.storage = SyllabusFileStorage(directory: directory ?? SyllabusFileStorage.defaultDirectory)
        self.catalogue = catalogue
        self.hasCompletedOnboarding = defaults.bool(forKey: Self.onboardingCompletedKey)
        self.dismissedAutomaticIDs = Set(defaults.stringArray(forKey: Self.dismissedAutomaticKey) ?? [])

        do {
            syllabus = try storage.loadSyllabus()
        } catch {
            loadError = "Your saved syllabus couldn't be read. Upload it again from Profile › Syllabus."
        }
        do {
            caseMappings = try storage.loadMappings().filter { $0.syllabusID == syllabus?.id }
        } catch {
            mappingError = "Your case-to-topic mappings couldn't be read."
        }
        // A saved syllabus implies onboarding finished, even if the flag was lost.
        if syllabus != nil && !hasCompletedOnboarding {
            markOnboardingComplete()
        }
        refreshAutomaticMappings()
    }

    /// Saves (or replaces) the syllabus and its original document, then completes onboarding.
    func save(_ syllabus: Syllabus, original document: SyllabusDocument) async throws {
        let previousFileName = self.syllabus?.source.storedFileName
        let saved = try await storage.save(syllabus, original: document.data, replacingOriginalNamed: previousFileName)
        let carried = carriedOverMappings(from: self.syllabus, to: saved)
        self.syllabus = saved
        loadError = nil
        markOnboardingComplete()
        replaceMappings(with: carried)
        refreshAutomaticMappings()
    }

    // MARK: - Case-to-topic mappings

    /// Hand-made and automatic mappings together, without duplicates or dismissed ones.
    var allMappings: [CaseTopicMapping] {
        let manualIDs = Set(caseMappings.map(\.id))
        return caseMappings + automaticMappings.filter { !manualIDs.contains($0.id) && !dismissedAutomaticIDs.contains($0.id) }
    }

    /// Case IDs mapped to any topic of the current syllabus.
    var mappedCaseIDs: Set<String> { Set(allMappings.map(\.caseID)) }

    func caseIDs(inTopic topicID: UUID) -> Set<String> {
        Set(allMappings.filter { $0.topicID == topicID }.map(\.caseID))
    }

    func caseIDs(inUnit unitID: UUID) -> Set<String> {
        Set(allMappings.filter { $0.unitID == unitID }.map(\.caseID))
    }

    func caseIDs(inSubject subjectID: UUID) -> Set<String> {
        Set(allMappings.filter { $0.subjectID == subjectID }.map(\.caseID))
    }

    /// Topics a case is mapped to, in syllabus order.
    func topicLocations(forCase caseID: String) -> [SyllabusTopicLocation] {
        let topicIDs = Set(allMappings.filter { $0.caseID == caseID }.map(\.topicID))
        return (syllabus?.topicLocations ?? []).filter { topicIDs.contains($0.topic.id) }
    }

    func isCase(_ caseID: String, mappedTo topicID: UUID) -> Bool {
        allMappings.contains { $0.caseID == caseID && $0.topicID == topicID }
    }

    /// Links a case to a topic by hand.
    func mapCase(_ caseID: String, to location: SyllabusTopicLocation) {
        let mappingID = "\(location.topic.id.uuidString)|\(caseID)"
        if dismissedAutomaticIDs.remove(mappingID) != nil { persistDismissed() }
        guard let syllabus, !isCase(caseID, mappedTo: location.topic.id) else { return }
        var updated = caseMappings
        updated.append(CaseTopicMapping(
            caseID: caseID, syllabusID: syllabus.id, subjectID: location.subject.id,
            unitID: location.unit.id, topicID: location.topic.id, reviewedAt: .now
        ))
        replaceMappings(with: updated)
    }

    func unmapCase(_ caseID: String, from topicID: UUID) {
        let mappingID = "\(topicID.uuidString)|\(caseID)"
        if automaticMappings.contains(where: { $0.id == mappingID }), dismissedAutomaticIDs.insert(mappingID).inserted {
            persistDismissed()
        }
        replaceMappings(with: caseMappings.filter { !($0.caseID == caseID && $0.topicID == topicID) })
    }

    /// Most topics one case is linked to automatically.
    static let maxAutomaticTopicsPerCase = 3

    /// Maps every catalogue case to the syllabus topics it relates to. A case is linked to its
    /// best-matching topic and to other strong matches, so subjects fill up on their own.
    func refreshAutomaticMappings() {
        guard let syllabus else { automaticMappings = []; return }
        let locations = syllabus.topicLocations
        guard !locations.isEmpty else { automaticMappings = []; return }
        var result: [CaseTopicMapping] = []
        for legalCase in catalogue() {
            let matches = CaseTopicSuggester.rankedMatches(for: legalCase, in: locations)
                .filter { $0.score >= CaseTopicSuggester.minimumScore }
            guard let best = matches.first else { continue }
            let strong = matches.filter { $0.relevance >= best.relevance * 0.75 }
                .prefix(Self.maxAutomaticTopicsPerCase)
            for match in strong {
                result.append(CaseTopicMapping(
                    caseID: legalCase.id, syllabusID: syllabus.id, subjectID: match.location.subject.id,
                    unitID: match.location.unit.id, topicID: match.location.topic.id, reviewedAt: .now
                ))
            }
        }
        automaticMappings = result
    }

    private func persistDismissed() {
        defaults.set(dismissedAutomaticIDs.sorted(), forKey: Self.dismissedAutomaticKey)
    }

    private func replaceMappings(with mappings: [CaseTopicMapping]) {
        do {
            try storage.saveMappings(mappings)
            caseMappings = mappings
            mappingError = nil
        } catch {
            mappingError = "Your case-to-topic mapping couldn't be saved."
        }
    }

    /// Keeps a reviewed mapping when the replacement syllabus contains the identical topic
    /// (same subject, unit and topic wording). Anything else must be reviewed again.
    private func carriedOverMappings(from old: Syllabus?, to new: Syllabus) -> [CaseTopicMapping] {
        guard let old else { return [] }
        func key(_ location: SyllabusTopicLocation) -> String {
            [location.subject.title ?? location.subject.code ?? "", location.unit.title ?? "", location.topic.title]
                .joined(separator: "\u{1F}")
        }
        let oldKeys = Dictionary(old.topicLocations.map { ($0.topic.id, key($0)) }, uniquingKeysWith: { first, _ in first })
        let newByKey = Dictionary(new.topicLocations.map { (key($0), $0) }, uniquingKeysWith: { first, _ in first })

        return caseMappings.compactMap { mapping in
            guard let oldKey = oldKeys[mapping.topicID], let location = newByKey[oldKey] else { return nil }
            return CaseTopicMapping(
                caseID: mapping.caseID, syllabusID: new.id, subjectID: location.subject.id,
                unitID: location.unit.id, topicID: location.topic.id, reviewedAt: mapping.reviewedAt
            )
        }
    }

    private func markOnboardingComplete() {
        hasCompletedOnboarding = true
        defaults.set(true, forKey: Self.onboardingCompletedKey)
    }
}

/// File-system access for syllabus data, kept off the main actor.
nonisolated struct SyllabusFileStorage: Sendable {
    let directory: URL

    static var defaultDirectory: URL {
        URL.applicationSupportDirectory.appending(path: "Syllabus", directoryHint: .isDirectory)
    }

    private var syllabusURL: URL { directory.appending(path: "syllabus.json") }
    private var mappingsURL: URL { directory.appending(path: "case-mappings.json") }

    func loadMappings() throws -> [CaseTopicMapping] {
        guard FileManager.default.fileExists(atPath: mappingsURL.path(percentEncoded: false)) else { return [] }
        return try Self.decoder.decode([CaseTopicMapping].self, from: Data(contentsOf: mappingsURL))
    }

    /// Small enough to write synchronously, which keeps rapid toggles in order.
    func saveMappings(_ mappings: [CaseTopicMapping]) throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try Self.encoder.encode(mappings).write(to: mappingsURL, options: [.atomic, .completeFileProtectionUnlessOpen])
    }
    private var originalsDirectory: URL { directory.appending(path: "Originals", directoryHint: .isDirectory) }

    func originalURL(named fileName: String) -> URL {
        originalsDirectory.appending(path: fileName)
    }

    /// Small enough to read synchronously at launch so routing never flickers.
    func loadSyllabus() throws -> Syllabus? {
        guard FileManager.default.fileExists(atPath: syllabusURL.path(percentEncoded: false)) else { return nil }
        let data = try Data(contentsOf: syllabusURL)
        return try Self.decoder.decode(Syllabus.self, from: data)
    }

    @concurrent
    func save(_ syllabus: Syllabus, original: Data, replacingOriginalNamed previousFileName: String?) async throws -> Syllabus {
        let fileManager = FileManager.default
        try fileManager.createDirectory(at: originalsDirectory, withIntermediateDirectories: true)

        var syllabus = syllabus
        let fileName = "\(syllabus.id.uuidString).\(syllabus.source.format.storedFileExtension)"
        syllabus.source.storedFileName = fileName

        let originalURL = originalURL(named: fileName)
        try original.write(to: originalURL, options: [.atomic, .completeFileProtectionUnlessOpen])
        do {
            let json = try Self.encoder.encode(syllabus)
            try json.write(to: syllabusURL, options: [.atomic, .completeFileProtectionUnlessOpen])
        } catch {
            try? fileManager.removeItem(at: originalURL)
            throw error
        }

        if let previousFileName, previousFileName != fileName {
            try? fileManager.removeItem(at: self.originalURL(named: previousFileName))
        }
        return syllabus
    }

    private static var encoder: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.sortedKeys]
        return encoder
    }

    private static var decoder: JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }
}
