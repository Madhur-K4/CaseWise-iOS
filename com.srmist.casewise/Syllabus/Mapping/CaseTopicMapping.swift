import Foundation

/// A case study linked to one topic of the student's syllabus.
///
/// Mappings live next to the student's syllabus in `SyllabusStore`, never in the bundled case
/// catalogue. Most are created automatically from `CaseTopicSuggester`; the student can add
/// or remove topics by hand.
nonisolated struct CaseTopicMapping: Codable, Sendable, Hashable, Identifiable {
    let caseID: String
    let syllabusID: UUID
    let subjectID: UUID
    let unitID: UUID
    let topicID: UUID
    let reviewedAt: Date

    var id: String { "\(topicID.uuidString)|\(caseID)" }
}

/// One topic together with the unit and subject that contain it.
nonisolated struct SyllabusTopicLocation: Sendable, Hashable, Identifiable {
    let subject: SyllabusSubject
    let unit: SyllabusUnit
    let topic: SyllabusTopic
    /// Position in the uploaded syllabus, used to keep the document's order.
    let order: Int

    var id: UUID { topic.id }

    var subjectTitle: String { subject.title ?? subject.code ?? "Untitled subject" }
    var unitTitle: String? { unit.title }

    /// "Subject › Unit › Topic", omitting levels the syllabus doesn't name.
    var path: String {
        [subjectTitle, unit.title, topic.title].compactMap(\.self).joined(separator: " › ")
    }
}

extension Syllabus {
    /// Every topic in document order.
    nonisolated var topicLocations: [SyllabusTopicLocation] {
        var locations: [SyllabusTopicLocation] = []
        for subject in subjects {
            for unit in subject.units {
                for topic in unit.topics {
                    locations.append(SyllabusTopicLocation(subject: subject, unit: unit, topic: topic, order: locations.count))
                }
            }
        }
        return locations
    }
}

/// Ranks syllabus topics that relate to a case. `SyllabusStore` maps each case to its strong
/// matches automatically. Matching uses the case's legal topics and statutes, a
/// small vocabulary of related legal concepts, and simple word stemming.
nonisolated enum CaseTopicSuggester {
    struct Match: Sendable {
        let location: SyllabusTopicLocation
        /// Number of shared terms (concept-backed terms count twice).
        let score: Int
        /// Score relative to the topic's length, so short, specific topics outrank long
        /// topics that share a few incidental words.
        let relevance: Double
    }

    static func suggestions(for legalCase: LegalCase, in locations: [SyllabusTopicLocation], limit: Int = 5) -> [SyllabusTopicLocation] {
        rankedMatches(for: legalCase, in: locations).prefix(limit).map(\.location)
    }

    /// The minimum score for a topic to be suggested in the case library.
    static let minimumScore = 2

    /// The strongest suggested topic for a case, if it clears `minimumScore`.
    static func bestMatch(for legalCase: LegalCase, in locations: [SyllabusTopicLocation]) -> Match? {
        rankedMatches(for: legalCase, in: locations).first { $0.score >= minimumScore }
    }

    /// Topics sharing terms with the case. A term counts once for appearing in the case's own
    /// topics or statutes, and once more when a related legal concept also points to it.
    static func rankedMatches(for legalCase: LegalCase, in locations: [SyllabusTopicLocation]) -> [Match] {
        let (direct, related) = caseTerms(for: legalCase)
        guard !direct.isEmpty || !related.isEmpty else { return [] }

        var scored: [Match] = []
        for location in locations {
            let topicTerms = stems(in: ([location.topic.title] + location.topic.subtopics).joined(separator: " "))
            let score = topicTerms.intersection(direct).count + topicTerms.intersection(related).count
            guard score > 0 else { continue }
            let relevance = Double(score) / Double(topicTerms.count).squareRoot()
            scored.append(Match(location: location, score: score, relevance: relevance))
        }
        scored.sort { lhs, rhs in
            lhs.relevance == rhs.relevance ? lhs.location.order < rhs.location.order : lhs.relevance > rhs.relevance
        }
        return scored
    }

    static func caseTerms(for legalCase: LegalCase) -> (direct: Set<String>, related: Set<String>) {
        let phrases: [String] = (legalCase.legalTopics ?? []) + (legalCase.relevantStatutes ?? [])
        let lowered = phrases.map { $0.lowercased() }
        let related = relatedConcepts
            .filter { concept in lowered.contains { $0.contains(concept.cue) } }
            .map(\.related)
            .joined(separator: " ")
        return (stems(in: phrases.joined(separator: " ")), stems(in: related))
    }

    /// Legal concepts in case records and the wording syllabi commonly use for them.
    private static let relatedConcepts: [(cue: String, related: String)] = [
        ("rape", "sexual offences"),
        ("sexual", "sexual offences"),
        ("modesty", "sexual offences"),
        ("cruelty by husband", "domestic violence"),
        ("dowry", "domestic violence"),
        ("arrest", "arrest"),
        ("anticipatory bail", "arrest"),
        ("personal liberty", "arrest"),
        ("detention", "arrest custodial"),
        ("confession", "confessions admissibility relevancy"),
        ("admissibility", "admissibility relevancy"),
        ("witness", "witnesses"),
        ("in camera", "victims protection"),
        ("anonymity of victim", "victims protection"),
        ("prosecutrix", "victims"),
        ("testimony", "evidence"),
        ("corroboration", "evidence"),
        ("appreciation of evidence", "evidence"),
        ("circumstantial evidence", "evidence"),
        ("quashing of fir", "investigation"),
        ("closure report", "investigation"),
        ("cognizance", "investigation"),
        ("delay in fir", "investigation"),
        ("appeal against acquittal", "accused fair trial"),
        ("presumption of innocence", "accused fair trial"),
        ("benefit of doubt", "accused fair trial"),
        ("delay in criminal trial", "speedy"),
        ("constitutional validity", "constitutional judicial review"),
        ("sentenc", "sentencing"),
    ]

    /// Words too common in law syllabi to signal a real match.
    private static let stopWords: Set<String> = [
        "the", "and", "of", "in", "to", "for", "on", "with", "under", "law", "laws", "act", "section",
        "sections", "indian", "code", "concept", "meaning", "nature", "scope", "introduction",
        "criminal", "crime", "crimes", "justice", "offence", "offences", "rights", "right", "human",
        "legal", "state", "court", "courts", "high", "power", "powers", "india", "system", "process",
        "theory", "theories", "role", "issues", "types", "other", "various", "penal", "procedure",
        "sanhita", "bharatiya", "nagarik", "suraksha", "nyaya", "general", "principles", "burden", "proof",
    ]

    private static func stems(in text: String) -> Set<String> {
        Set(text.lowercased()
            .split { !$0.isLetter }
            .map(String.init)
            .filter { $0.count >= 4 && !stopWords.contains($0) }
            .map(stem))
    }

    /// Crude stem: the first six letters, so "confession" and "confessions" match. Words
    /// whose six-letter prefix is shared by unrelated words keep a longer prefix.
    private static func stem(_ word: String) -> String {
        for prefix in ["identit", "identif"] where word.hasPrefix(prefix) { return prefix }
        return String(word.prefix(6))
    }
}
