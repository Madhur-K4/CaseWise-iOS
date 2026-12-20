import Foundation

/// A syllabus extracted from the student's own university document.
///
/// Every title is stored exactly as it appears in the source document. Optional titles are
/// `nil` when the document does not state them; CaseWise never fills them in.
nonisolated struct Syllabus: Codable, Sendable, Hashable, Identifiable {
    static let currentSchemaVersion = 1

    var id: UUID
    var schemaVersion: Int
    var university: String?
    var programme: String?
    var semesters: [SyllabusSemester]
    var source: SyllabusSourceDocument
    var extractedAt: Date

    init(
        id: UUID = UUID(),
        university: String?,
        programme: String?,
        semesters: [SyllabusSemester],
        source: SyllabusSourceDocument,
        extractedAt: Date = .now
    ) {
        self.id = id
        self.schemaVersion = Self.currentSchemaVersion
        self.university = university
        self.programme = programme
        self.semesters = semesters
        self.source = source
        // Whole seconds, so the value survives the ISO 8601 round trip unchanged.
        self.extractedAt = Date(timeIntervalSinceReferenceDate: extractedAt.timeIntervalSinceReferenceDate.rounded(.down))
    }

    var subjects: [SyllabusSubject] { semesters.flatMap(\.subjects) }

    /// Number of semesters the document explicitly names.
    var namedSemesterCount: Int { semesters.count(where: { $0.title != nil }) }

    var unitCount: Int { subjects.reduce(0) { $0 + $1.units.count } }

    var topicCount: Int { subjects.reduce(0) { $0 + $1.topicCount } }
}

nonisolated struct SyllabusSemester: Codable, Sendable, Hashable, Identifiable {
    var id: UUID = UUID()
    /// The semester heading as printed, e.g. "SEMESTER – I". `nil` if the document has none.
    var title: String?
    var subjects: [SyllabusSubject]
}

nonisolated struct SyllabusSubject: Codable, Sendable, Hashable, Identifiable {
    var id: UUID = UUID()
    /// The course code or paper number as printed, e.g. "LLM101" or "Paper II".
    var code: String?
    /// The subject title as printed. `nil` if units were found without a subject heading.
    var title: String?
    var units: [SyllabusUnit]

    var topicCount: Int { units.reduce(0) { $0 + $1.topics.count } }
}

nonisolated struct SyllabusUnit: Codable, Sendable, Hashable, Identifiable {
    var id: UUID = UUID()
    /// The unit heading as printed, e.g. "UNIT I – INTRODUCTION". `nil` for topics listed
    /// under a subject without any unit heading.
    var title: String?
    var topics: [SyllabusTopic]
}

nonisolated struct SyllabusTopic: Codable, Sendable, Hashable, Identifiable {
    var id: UUID = UUID()
    var title: String
    var subtopics: [String]
}

/// Metadata about the original file kept on device.
nonisolated struct SyllabusSourceDocument: Codable, Sendable, Hashable {
    var originalFileName: String
    var format: SyllabusFileFormat
    var byteCount: Int
    var pageCount: Int?
    var extractionMethod: SyllabusExtractionMethod
    /// File name inside the app's syllabus storage directory. Set by `SyllabusStore` on save.
    var storedFileName: String?
}

nonisolated enum SyllabusExtractionMethod: String, Codable, Sendable, Hashable {
    /// Text read directly from the document.
    case embeddedText
    /// Text recognised on device with Vision.
    case textRecognition
    /// Some pages had embedded text and others were recognised with Vision.
    case mixed
}
