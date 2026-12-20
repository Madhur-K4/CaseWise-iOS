import Testing
@testable import com_srmist_casewise

@Suite("Syllabus parser")
struct SyllabusParserTests {
    private let parser = SyllabusParser()

    @Test("Builds the full hierarchy from document paragraphs")
    func parsesFullHierarchy() throws {
        let outline = parser.parse(Fixtures.paragraphs(Fixtures.sampleLines))
        try SampleExpectations.verifyFull(outline)
    }

    @Test("Leaves university and programme empty when the document doesn't state them")
    func doesNotInventFrontMatter() {
        let outline = parser.parse(Fixtures.paragraphs([
            "UNIT 1 - Nature of Crime",
            "Elements of Crime; Stages of Crime",
        ]))
        #expect(outline.university == nil)
        #expect(outline.programme == nil)
        #expect(outline.semesters.count == 1)
        #expect(outline.semesters[0].title == nil)
        #expect(outline.semesters[0].subjects[0].title == nil)
        #expect(outline.semesters[0].subjects[0].code == nil)
        #expect(outline.semesters[0].subjects[0].units[0].title == "UNIT 1 - Nature of Crime")
        #expect(outline.semesters[0].subjects[0].units[0].topics.map(\.title) == ["Elements of Crime", "Stages of Crime"])
    }

    @Test("Restarted unit numbering starts a separate, untitled subject")
    func unitNumberingRestart() {
        let outline = parser.parse(Fixtures.paragraphs([
            "Semester 1",
            "UNIT I Introduction",
            "Topic A",
            "UNIT II Development",
            "Topic B",
            "UNIT I Basics",
            "Topic C",
        ]))
        let subjects = outline.semesters[0].subjects
        #expect(subjects.count == 2)
        #expect(subjects.map(\.units.count) == [2, 1])
        #expect(subjects[1].title == nil)
    }

    @Test("Reading lists, objectives and outcomes are not topics")
    func skipsNonTopicSections() {
        let outline = parser.parse(Fixtures.paragraphs(Fixtures.sampleLines))
        let everything = outline.semesters.flatMap(\.subjects).flatMap(\.units).flatMap(\.topics)
            .flatMap { [$0.title] + $0.subtopics }
        #expect(!everything.contains { $0.contains("Author") })
        #expect(!everything.contains { $0.contains("introduce students") })
    }

    @Test("Table layouts with labels and values on separate lines")
    func tableLabelLayout() {
        let outline = parser.parse(Fixtures.visualLines([
            "SEMESTER III",
            "Course Code",
            "LLM301",
            "Course Title",
            "Law of Evidence",
            "UNIT I",
            "Relevancy of Facts; Admissions and Confessions.",
        ]))
        let subject = outline.semesters[0].subjects[0]
        #expect(outline.semesters[0].title == "SEMESTER III")
        #expect(subject.code == "LLM301")
        #expect(subject.title == "Law of Evidence")
        #expect(subject.units[0].title == "UNIT I")
        #expect(subject.units[0].topics.map(\.title) == ["Relevancy of Facts", "Admissions and Confessions"])
    }

    @Test("Word list levels become topics and subtopics")
    func docxListLevels() {
        let text = ExtractedText(lines: [
            .init(text: "Paper II: Constitutional Law", style: .heading(level: 2)),
            .init(text: "Unit 1: Fundamental Rights", style: .heading(level: 3)),
            .init(text: "Right to Equality", style: .listItem(level: 0)),
            .init(text: "Article 14", style: .listItem(level: 1)),
            .init(text: "Article 15", style: .listItem(level: 1)),
            .init(text: "Right to Freedom", style: .listItem(level: 0)),
        ], layout: .paragraphs, pageCount: nil, method: .embeddedText)

        let subject = parser.parse(text).semesters[0].subjects[0]
        #expect(subject.code == "Paper II")
        #expect(subject.title == "Constitutional Law")
        #expect(subject.units[0].title == "Unit 1: Fundamental Rights")
        #expect(subject.units[0].topics.map(\.title) == ["Right to Equality", "Right to Freedom"])
        #expect(subject.units[0].topics[0].subtopics == ["Article 14", "Article 15"])
    }

    @Test("Running headers and page numbers are removed")
    func removesRunningHeaders() {
        var lines: [ExtractedText.Line] = []
        for page in 0..<3 {
            lines.append(.init(text: "Example University – LL.M. Syllabus", page: page))
            if page == 0 {
                lines.append(.init(text: "SEMESTER I", page: page))
                lines.append(.init(text: "Course Title: Jurisprudence", page: page))
            }
            lines.append(.init(text: "UNIT \(page + 1)", page: page))
            lines.append(.init(text: ["Natural Law.", "Legal Positivism.", "Sociological School."][page], page: page))
            lines.append(.init(text: "Page \(page + 1) of 3", page: page))
        }
        let outline = parser.parse(ExtractedText(lines: lines, layout: .visualLines, pageCount: 3, method: .embeddedText))
        let topics = outline.semesters[0].subjects[0].units.flatMap(\.topics).map(\.title)
        #expect(topics == ["Natural Law", "Legal Positivism", "Sociological School"])
        #expect(outline.university == "Example University – LL.M. Syllabus")
    }

    @Test("Headings merged into one line by PDFKit are split apart")
    func splitsMergedPDFLines() {
        let outline = parser.parse(Fixtures.visualLines([
            "EXAMPLE UNIVERSITY OF LAW",
            "School of Legal Studies LL.M. (Criminal Law and Criminal Justice)",
            "SEMESTER I",
            "Course Code: LLM101 Course Title: Criminal Justice and Human Rights Course Objectives To introduce students. UNIT I - INTRODUCTION (12 Hours)",
            "Concept of Human Rights; International Bill of Rights. UNIT II - RIGHTS OF THE ACCUSED",
            "Fair Trial; Speedy Trial. Text Books",
            "1. A. Author, Human Rights, 2019.",
        ]))
        #expect(outline.programme == "LL.M. (Criminal Law and Criminal Justice)")
        let subject = outline.semesters[0].subjects[0]
        #expect(subject.code == "LLM101")
        #expect(subject.title == "Criminal Justice and Human Rights")
        #expect(subject.units.map(\.title) == ["UNIT I - INTRODUCTION", "UNIT II - RIGHTS OF THE ACCUSED"])
        #expect(subject.units[0].topics.map(\.title) == ["Concept of Human Rights", "International Bill of Rights"])
        #expect(subject.units[1].topics.map(\.title) == ["Fair Trial", "Speedy Trial"])
    }

    @Test("Wrapped PDF lines are joined, hard breaks are not")
    func joinsWrappedLines() {
        let outline = parser.parse(Fixtures.visualLines([
            "Course Title: Criminal Justice and Human Rights",
            "UNIT II - RIGHTS OF THE ACCUSED",
            "Rights during Investigation: Right to Silence, Right to Counsel,",
            "Protection against Self-Incrimination",
            "Fair Trial; Speedy Trial.",
        ]))
        let topics = outline.semesters[0].subjects[0].units[0].topics
        #expect(topics.map(\.title) == ["Rights during Investigation", "Fair Trial", "Speedy Trial"])
        #expect(topics[0].subtopics == ["Right to Silence", "Right to Counsel", "Protection against Self-Incrimination"])
    }

    @Test("Statute citations inside a unit are topics, not subjects")
    func statuteCitationsStayTopics() {
        let outline = parser.parse(Fixtures.paragraphs([
            "Course Title: Criminal Law",
            "UNIT I",
            "IPC 1860 Offences Against Human Body",
            "BNS 2023 Offences Against Property",
        ]))
        let subjects = outline.semesters[0].subjects
        #expect(subjects.count == 1)
        #expect(subjects[0].units[0].topics.map(\.title) == ["IPC 1860 Offences Against Human Body", "BNS 2023 Offences Against Property"])
    }

    @Test("Commas before numbers and citations do not split subtopics")
    func keepsCitationsTogether() {
        let outline = parser.parse(Fixtures.paragraphs([
            "Course Title: Criminal Law",
            "UNIT I",
            "Homicide: Sections 299, 300 IPC, Culpable Homicide",
        ]))
        let topic = outline.semesters[0].subjects[0].units[0].topics[0]
        #expect(topic.title == "Homicide")
        #expect(topic.subtopics == ["Sections 299, 300 IPC", "Culpable Homicide"])
    }

    @Test("A subject named in an overview table is merged with its detailed section")
    func mergesOverviewAndDetails() {
        let outline = parser.parse(Fixtures.paragraphs([
            "SEMESTER I",
            "LLM101 Criminal Justice and Human Rights 4 0 0 4",
            "LLM102 Criminology and Penology 4 0 0 4",
            "Course Code: LLM101",
            "Course Title: Criminal Justice and Human Rights",
            "UNIT I",
            "Concept of Human Rights",
        ]))
        let subjects = outline.semesters[0].subjects
        #expect(subjects.map(\.code) == ["LLM101", "LLM102"])
        #expect(subjects[0].title == "Criminal Justice and Human Rights")
        #expect(subjects[0].units.count == 1)
        #expect(subjects[1].units.isEmpty)
    }

    @Test("OCR misreads of Roman numerals in unit headings are corrected, embedded text is not")
    func correctsRecognisedNumerals() {
        let lines = ["Course Title: Cyber Law", "UNIT I - CYBER CRIMES", "Hacking", "UNIT I| - DIGITAL EVIDENCE", "Collection of Evidence"]
        var recognised = Fixtures.visualLines(lines)
        recognised.method = .textRecognition
        let units = parser.parse(recognised).semesters[0].subjects[0].units
        #expect(units.map(\.title) == ["UNIT I - CYBER CRIMES", "UNIT II - DIGITAL EVIDENCE"])

        let embedded = parser.parse(Fixtures.visualLines(lines)).semesters[0].subjects
        #expect(embedded[0].units.first?.title == "UNIT I - CYBER CRIMES")
    }

    @Test("Returns nothing for text that is not a syllabus")
    func nonSyllabusText() {
        let outline = parser.parse(Fixtures.paragraphs(["Dear student,", "Please find attached the timetable."]))
        #expect(outline.semesters.isEmpty)
    }
}

/// Expected structure of `Fixtures.sampleLines`.
enum SampleExpectations {
    static func verifyStructure(_ outline: SyllabusOutline) throws {
        #expect(outline.university == "EXAMPLE UNIVERSITY OF LAW")
        #expect(outline.programme == "LL.M. (Criminal Law and Criminal Justice)")
        try #require(outline.semesters.count == 2)
        #expect(outline.semesters.map(\.title) == ["SEMESTER I", "SEMESTER II"])

        let first = outline.semesters[0].subjects
        try #require(first.count == 2)
        #expect(first.map(\.code) == ["LLM101", "LLM102"])
        #expect(first.map(\.title) == ["Criminal Justice and Human Rights", "Criminology, Penology and Victimology"])
        #expect(first[0].units.map(\.title) == ["UNIT I - INTRODUCTION", "UNIT II - RIGHTS OF THE ACCUSED"])
        #expect(first[1].units.map(\.title) == ["UNIT I - CRIMINOLOGY", "UNIT II - PENOLOGY"])

        let second = outline.semesters[1].subjects
        try #require(second.count == 1)
        #expect(second[0].code == "LLM201")
        #expect(second[0].title == "Cyber Crimes and Cyber Forensics")
        #expect(second[0].units.map(\.title) == ["UNIT I - CYBER CRIMES", "UNIT II - DIGITAL EVIDENCE"])
        #expect(second[0].units[0].topics.map(\.title) == ["Hacking", "Identity Theft", "Cyber Stalking"])
    }

    static func verifyFull(_ outline: SyllabusOutline) throws {
        try verifyStructure(outline)
        let justice = outline.semesters[0].subjects[0]
        #expect(justice.units[0].topics.map(\.title) == [
            "Concept of Human Rights", "Historical Development of Human Rights", "International Bill of Rights",
        ])
        #expect(justice.units[1].topics.map(\.title) == ["Rights during Investigation", "Fair Trial", "Speedy Trial"])
        #expect(justice.units[1].topics[0].subtopics == [
            "Right to Silence", "Right to Counsel", "Protection against Self-Incrimination",
        ])
        let criminology = outline.semesters[0].subjects[1]
        #expect(criminology.units[0].topics.map(\.title) == ["Meaning, Nature and Scope of Criminology", "Schools of Criminology"])
        #expect(criminology.units[1].topics.map(\.title) == ["Theories of Punishment"])
        #expect(criminology.units[1].topics[0].subtopics == ["Retributive", "Deterrent", "Reformative"])
    }
}
