import Foundation

enum CaseRepository {
    static func loadCases(from bundle: Bundle = .main) throws -> [LegalCase] {
        let cases: [LegalCase] = try decode("Cases", from: bundle)
        try validateUniqueIDs(cases.map(\.id), collection: "cases")
        try validate(cases)
        return cases.sorted { lhs, rhs in
            lhs.year == rhs.year ? lhs.title.localizedCaseInsensitiveCompare(rhs.title) == .orderedAscending : lhs.year > rhs.year
        }
    }

    static func loadQuizQuestions(from bundle: Bundle = .main) throws -> [QuizQuestion] {
        let questions: [QuizQuestion] = try decode("Quizzes", from: bundle)
        try validateUniqueIDs(questions.map(\.id), collection: "quiz questions")
        let caseIDs = Set(try loadCases(from: bundle).map(\.id))
        try validate(questions, caseIDs: caseIDs)
        return questions
    }

    /// Checks each question so new (hand-written or AI-generated) questions can't enter the
    /// library with a dangling case reference, an unusable answer index, or blank hint/citation text.
    ///
    /// `nonisolated` so AI generators (which run off the main actor) can validate their own
    /// output before returning it.
    nonisolated static func validate(_ questions: [QuizQuestion], caseIDs: Set<String>) throws {
        for question in questions {
            guard caseIDs.contains(question.caseID) else {
                throw RepositoryError.invalidRecord("Quiz ‘\(question.id)’ refers to missing case ‘\(question.caseID)’. ")
            }
            guard !question.options.isEmpty,
                  question.correctAnswerIndex >= 0,
                  question.correctAnswerIndex < question.options.count else {
                throw RepositoryError.invalidRecord("Quiz ‘\(question.id)’ has an invalid answer index or no options.")
            }
            for (field, value) in [("hint", question.hint), ("citation", question.citation)] {
                if let value, value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    throw RepositoryError.invalidRecord("Quiz ‘\(question.id)’ has an empty \(field); omit the field instead of sending blank text.")
                }
            }
        }
    }

    static func loadCase(id: String, from bundle: Bundle = .main) throws -> LegalCase? {
        try loadCases(from: bundle).first { $0.id == id }
    }

    private static func decode<T: Decodable>(_ name: String, from bundle: Bundle) throws -> T {
        guard let url = bundle.url(forResource: name, withExtension: "json") else {
            throw RepositoryError.fileNotFound("\(name).json")
        }
        do {
            return try JSONDecoder().decode(T.self, from: Data(contentsOf: url))
        } catch let error as DecodingError {
            throw RepositoryError.decodingFailed(name, error)
        } catch {
            throw RepositoryError.readFailed(name, error)
        }
    }

    /// Checks each record so new official judgments can't enter the library with missing or
    /// inconsistent court, date, citation, status or source information.
    static func validate(_ cases: [LegalCase]) throws {
        for item in cases {
            func fail(_ reason: String) -> RepositoryError {
                .invalidRecord("Case ‘\(item.id)’ \(reason)")
            }
            let required = [item.title, item.topic, item.facts, item.legalIssue, item.judgment, item.legalPrinciple]
            guard required.allSatisfy({ !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }) else {
                throw fail("is missing a required text field.")
            }
            guard (1800...2100).contains(item.year) else { throw fail("has an implausible year \(item.year).") }
            guard item.officialSourceURL != nil else { throw fail("needs an https official source URL.") }
            if item.judgmentDate != nil, item.judgmentDateValue == nil {
                throw fail("has a judgment date that is not in ‘d MMMM yyyy’ form.")
            }
            if let court = item.court {
                guard !court.trimmingCharacters(in: .whitespaces).isEmpty else { throw fail("has an empty court name.") }
                if let declared = item.courtType, let implied = CourtType(officialCourtName: court), declared != implied {
                    throw fail("declares ‘\(declared.rawValue)’ but its court is ‘\(court)’.")
                }
            } else if item.courtType != nil {
                throw fail("declares a court type without an official court name.")
            }
            if item.caseStatus != nil, item.verifiedStatus == nil {
                throw fail("has an unrecognised case status ‘\(item.caseStatus ?? "")’.")
            }
            if let citations = item.citations,
               citations.contains(where: { $0.trimmingCharacters(in: .whitespaces).isEmpty }) {
                throw fail("has an empty citation.")
            }
        }
    }

    private static func validateUniqueIDs(_ ids: [String], collection: String) throws {
        var seen = Set<String>()
        for id in ids where id.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || !seen.insert(id).inserted {
            throw RepositoryError.invalidRecord("The bundled \(collection) contain an empty or duplicate ID: ‘\(id)’. ")
        }
    }
}

enum RepositoryError: LocalizedError {
    case fileNotFound(String)
    case decodingFailed(String, Error)
    case readFailed(String, Error)
    case invalidRecord(String)

    var errorDescription: String? {
        switch self {
        case .fileNotFound(let filename): return "\(filename) was not found in the app bundle. Confirm it is included in Copy Bundle Resources."
        case .decodingFailed(let filename, let error): return "\(filename).json could not be decoded: \(error.localizedDescription)"
        case .readFailed(let filename, let error): return "\(filename).json could not be read: \(error.localizedDescription)"
        case .invalidRecord(let message): return "Bundled content validation failed. \(message)"
        }
    }
}
