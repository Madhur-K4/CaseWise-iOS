import Foundation

/// The hierarchy recovered from a syllabus document.
nonisolated struct SyllabusOutline: Sendable, Hashable {
    var university: String?
    var programme: String?
    var semesters: [SyllabusSemester]
}

/// Organises extracted syllabus text into semesters, subjects, units, topics and subtopics.
///
/// Rules:
/// - Titles are copied from the document. Only whitespace, list markers, trailing
///   punctuation and teaching-hour annotations such as "(12 Hours)" are removed.
/// - A level the document doesn't state stays `nil`; nothing is invented.
/// - Reading lists, objectives, outcomes and assessment sections are left out of the topics.
nonisolated struct SyllabusParser: Sendable {
    func parse(_ text: ExtractedText) -> SyllabusOutline {
        let patterns = SyllabusPatterns()
        let allLines = Self.normalisedLines(text, patterns: patterns)
        let frontMatter = Self.detectFrontMatter(in: allLines, patterns: patterns)
        let lines = Self.removingRunningHeaders(
            from: allLines,
            pageCount: text.pageCount,
            patterns: patterns,
            keeping: [frontMatter.programme].compactMap(\.self)
        )

        var builder = OutlineBuilder(layout: text.layout, wrapWidth: Self.typicalLineWidth(lines), patterns: patterns)
        for line in lines {
            builder.consume(line)
        }

        return SyllabusOutline(
            university: frontMatter.university,
            programme: frontMatter.programme,
            semesters: builder.finish()
        )
    }

    // MARK: - Pre-processing

    /// The length of a full-width line, used to tell wrapped lines from hard line breaks.
    private static func typicalLineWidth(_ lines: [ExtractedText.Line]) -> Int {
        let lengths = lines.map(\.text.count).sorted()
        guard !lengths.isEmpty else { return 80 }
        return max(40, lengths[Int(Double(lengths.count - 1) * 0.9)])
    }

    private static func normalisedLines(_ text: ExtractedText, patterns: SyllabusPatterns) -> [ExtractedText.Line] {
        let isRecognised = text.method != .embeddedText
        return text.lines.flatMap { line -> [ExtractedText.Line] in
            var cleaned = line.text.normalisedWhitespace
            if isRecognised { cleaned = patterns.correctingRecognisedNumerals(cleaned) }
            // PDFKit merges tightly spaced lines, so headings can land mid-line.
            let pieces = text.layout == .visualLines ? patterns.splittingMergedHeadings(cleaned) : [cleaned]
            return pieces.compactMap { piece in
                guard !piece.isEmpty, piece.wholeMatch(of: patterns.pageNumber) == nil else { return nil }
                var copy = line
                copy.text = piece
                return copy
            }
        }
    }

    /// Removes lines that repeat on most pages (running headers and footers).
    private static func removingRunningHeaders(
        from lines: [ExtractedText.Line],
        pageCount: Int?,
        patterns: SyllabusPatterns,
        keeping preserved: [String]
    ) -> [ExtractedText.Line] {
        guard let pageCount, pageCount >= 3 else { return lines }

        var pagesByKey: [String: Set<Int>] = [:]
        for line in lines {
            guard let page = line.page else { continue }
            pagesByKey[line.text.headerKey, default: []].insert(page)
        }
        let threshold = max(3, Int((Double(pageCount) * 0.6).rounded(.up)))
        let preservedKeys = Set(preserved.map(\.headerKey))
        let repeated = Set(pagesByKey.filter { $0.value.count >= threshold }.keys).subtracting(preservedKeys)
        guard !repeated.isEmpty else { return lines }

        return lines.filter { line in
            guard repeated.contains(line.text.headerKey) else { return true }
            // Never drop structural headings, even if a template repeats them.
            return patterns.isSemesterHeading(line.text) || patterns.unitHeading(in: line.text) != nil
        }
    }

    // MARK: - University and programme

    private struct FrontMatter {
        var university: String?
        var programme: String?
    }

    private static func detectFrontMatter(in lines: [ExtractedText.Line], patterns: SyllabusPatterns) -> FrontMatter {
        let firstStructural = lines.firstIndex { patterns.unitHeading(in: $0.text) != nil } ?? lines.count
        let candidates = lines.prefix(min(firstStructural, 80)).map(\.text)

        var result = FrontMatter()

        for line in candidates {
            if let match = line.firstMatch(of: patterns.universityLabel) {
                result.university = String(match.output.1).trimmingTitlePunctuation
                break
            }
        }
        if result.university == nil {
            let plausible = candidates.prefix(40).filter { $0.count <= 110 && $0.wordCount <= 16 && !$0.hasSuffix(".") }
            result.university = plausible.first { $0.contains(patterns.strongInstitution) }
                ?? plausible.first { $0.contains(patterns.weakInstitution) }
            result.university = result.university?.trimmingTitlePunctuation
        }

        for line in candidates {
            if let match = line.firstMatch(of: patterns.programmeLabel) {
                let value = String(match.output.1).trimmingTitlePunctuation
                if !value.isEmpty { result.programme = value; break }
            }
        }
        if result.programme == nil,
           let line = candidates.first(where: { line in
               line != result.university
                   && line.count <= 130
                   && !patterns.isSemesterHeading(line)
                   && (line.contains(patterns.degreeAbbreviation) || line.contains(patterns.degreeWords))
           }) {
            result.programme = patterns.programmeName(in: line).trimmingTitlePunctuation
        }
        return result
    }
}

// MARK: - Outline builder

private nonisolated struct OutlineBuilder {
    private enum SegmentLevel { case topic, subtopic }

    private struct Segment {
        var text: String
        var level: SegmentLevel
        /// Length of the segment's last visual line; `nil` when it can't wrap (DOCX paragraphs).
        var lastLineLength: Int?
    }

    private enum PendingLabel { case subjectTitle, subjectCode }

    private let layout: ExtractedText.Layout
    private let wrapWidth: Int
    private let patterns: SyllabusPatterns

    private var semesters: [SyllabusSemester] = []
    private var semesterIndex: Int?
    private var subjectIndex: Int?
    private var unitIndex: Int?
    private var lastUnitNumber: Int?
    private var segments: [Segment] = []
    private var preamble: [Segment] = []
    private var isSkippingSection = false
    private var pendingLabel: PendingLabel?
    private var pendingCode: String?
    private var tentativeSubjectIDs: Set<UUID> = []

    init(layout: ExtractedText.Layout, wrapWidth: Int, patterns: SyllabusPatterns) {
        self.layout = layout
        self.wrapWidth = wrapWidth
        self.patterns = patterns
    }

    mutating func consume(_ line: ExtractedText.Line) {
        let text = line.text

        if let label = pendingLabel {
            pendingLabel = nil
            if !patterns.isSemesterHeading(text), patterns.unitHeading(in: text) == nil {
                switch label {
                case .subjectTitle:
                    startSubject(code: nil, title: patterns.strippingCreditColumns(text))
                case .subjectCode:
                    assignCode(String(text.split(separator: " ").first ?? Substring(text)))
                }
                return
            }
        }

        if patterns.isIgnorable(text) { return }

        if patterns.isSemesterHeading(text) {
            startSemester(title: text.trimmingTitlePunctuation)
            return
        }

        if let unit = patterns.unitHeading(in: text) {
            startUnit(unit)
            return
        }

        if handleSubjectHeading(text, style: line.style) { return }

        if patterns.isSectionToSkip(text) {
            finishUnit()
            isSkippingSection = true
            return
        }

        addBody(text, style: line.style)
    }

    mutating func finish() -> [SyllabusSemester] {
        finishSubject()
        return semesters.compactMap { semester in
            var semester = semester
            semester.subjects = semester.subjects.compactMap { subject in
                var subject = subject
                subject.units = subject.units.filter { $0.title != nil || !$0.topics.isEmpty }
                if subject.units.isEmpty && (subject.title == nil || tentativeSubjectIDs.contains(subject.id)) {
                    return nil
                }
                return subject
            }
            return semester.subjects.isEmpty ? nil : semester
        }
    }

    // MARK: Subject headings

    private mutating func handleSubjectHeading(_ text: String, style: ExtractedText.Style) -> Bool {
        if let match = text.firstMatch(of: patterns.codeThenTitle) {
            startSubject(code: String(match.output.1), title: patterns.strippingCreditColumns(String(match.output.2)))
            return true
        }
        if let match = text.firstMatch(of: patterns.titleThenCode) {
            startSubject(code: String(match.output.2), title: patterns.strippingCreditColumns(String(match.output.1)))
            return true
        }
        if let match = text.firstMatch(of: patterns.titleLabel) {
            let value = patterns.strippingCreditColumns(String(match.output.1))
            if value.isEmpty { pendingLabel = .subjectTitle } else { startSubject(code: nil, title: value) }
            return true
        }
        if let match = text.firstMatch(of: patterns.codeLabel) {
            let value = String(match.output.1).trimmingTitlePunctuation
            if value.isEmpty { pendingLabel = .subjectCode } else { assignCode(value) }
            return true
        }
        if let match = text.firstMatch(of: patterns.paperHeading) {
            let title = patterns.strippingCreditColumns(String(match.output.2))
            if title.contains(where: \.isLetter), title.count >= 3 {
                startSubject(code: String(match.output.1).trimmingTitlePunctuation, title: title)
                return true
            }
        }
        if let match = text.wholeMatch(of: patterns.codedSubject) {
            let code = String(match.output.1)
            let title = patterns.strippingCreditColumns(String(match.output.2))
            if title.looksLikeTitle, isPlausibleCourseCode(code) {
                startSubject(code: code, title: title)
                return true
            }
        }
        if case .heading = style,
           semesterIndex != nil,
           text.count <= 100,
           patterns.unitHeading(in: text) == nil,
           !patterns.isSectionToSkip(text) {
            startSubject(code: nil, title: text.trimmingTitlePunctuation, isTentative: true)
            return true
        }
        return false
    }

    /// Statute citations such as "IPC 1860 Offences against…" look like course codes.
    /// Reject year-like numbers, and spaced codes while reading a unit's topics.
    private func isPlausibleCourseCode(_ code: String) -> Bool {
        let digits = code.filter(\.isNumber)
        if digits.count == 4, let year = Int(digits), (1800...2100).contains(year) { return false }
        let isReadingUnit = unitIndex != nil && !isSkippingSection
        return !(isReadingUnit && code.contains(" "))
    }

    private mutating func assignCode(_ code: String) {
        if let semesterIndex, let subjectIndex,
           semesters[semesterIndex].subjects[subjectIndex].code == nil,
           semesters[semesterIndex].subjects[subjectIndex].units.isEmpty {
            semesters[semesterIndex].subjects[subjectIndex].code = code
        } else {
            pendingCode = code
        }
    }

    // MARK: Structure

    private mutating func startSemester(title: String) {
        finishSubject()
        let key = title.comparisonKey
        if let existing = semesters.firstIndex(where: { $0.title?.comparisonKey == key }) {
            semesterIndex = existing
        } else {
            semesters.append(SyllabusSemester(title: title, subjects: []))
            semesterIndex = semesters.count - 1
        }
        subjectIndex = nil
        isSkippingSection = false
    }

    private mutating func startSubject(code: String?, title: String?, isTentative: Bool = false) {
        finishSubject()
        let code = code ?? pendingCode
        pendingCode = nil

        if let (existingSemester, existingSubject) = findSubject(code: code, title: title) {
            semesterIndex = existingSemester
            subjectIndex = existingSubject
            if semesters[existingSemester].subjects[existingSubject].code == nil {
                semesters[existingSemester].subjects[existingSubject].code = code
            }
            if semesters[existingSemester].subjects[existingSubject].title == nil {
                semesters[existingSemester].subjects[existingSubject].title = title
            }
        } else {
            let semester = ensureSemester()
            let subject = SyllabusSubject(code: code, title: title, units: [])
            if isTentative { tentativeSubjectIDs.insert(subject.id) }
            semesters[semester].subjects.append(subject)
            subjectIndex = semesters[semester].subjects.count - 1
        }
        lastUnitNumber = nil
        isSkippingSection = false
    }

    private mutating func startUnit(_ heading: SyllabusPatterns.UnitHeading) {
        finishUnit()
        var (semester, subject) = ensureSubject()

        // Unit numbering restarting ("UNIT I" after "UNIT V") means a new subject began
        // without a heading CaseWise could recognise. Keep them apart, untitled.
        if let number = heading.number, let last = lastUnitNumber, number <= last,
           !semesters[semester].subjects[subject].units.isEmpty {
            finishSubject()
            semesters[semester].subjects.append(SyllabusSubject(code: nil, title: nil, units: []))
            subject = semesters[semester].subjects.count - 1
            subjectIndex = subject
        }

        semesters[semester].subjects[subject].units.append(SyllabusUnit(title: heading.title, topics: []))
        unitIndex = semesters[semester].subjects[subject].units.count - 1
        lastUnitNumber = heading.number
        isSkippingSection = false

        if let body = heading.inlineBody, !body.isEmpty {
            addBody(body, style: .body)
        }
    }

    private mutating func ensureSemester() -> Int {
        if let semesterIndex { return semesterIndex }
        if let untitled = semesters.firstIndex(where: { $0.title == nil }) {
            semesterIndex = untitled
            return untitled
        }
        semesters.append(SyllabusSemester(title: nil, subjects: []))
        semesterIndex = semesters.count - 1
        return semesters.count - 1
    }

    private mutating func ensureSubject() -> (Int, Int) {
        let semester = ensureSemester()
        if let subjectIndex { return (semester, subjectIndex) }
        semesters[semester].subjects.append(SyllabusSubject(code: pendingCode, title: nil, units: []))
        pendingCode = nil
        subjectIndex = semesters[semester].subjects.count - 1
        return (semester, semesters[semester].subjects.count - 1)
    }

    private func findSubject(code: String?, title: String?) -> (Int, Int)? {
        for (semesterOffset, semester) in semesters.enumerated() {
            for (subjectOffset, subject) in semester.subjects.enumerated() {
                if let code, let existing = subject.code, existing.comparisonKey == code.comparisonKey {
                    return (semesterOffset, subjectOffset)
                }
                if let title, let existing = subject.title, existing.comparisonKey == title.comparisonKey {
                    return (semesterOffset, subjectOffset)
                }
            }
        }
        return nil
    }

    // MARK: Body text

    private mutating func addBody(_ text: String, style: ExtractedText.Style) {
        guard !isSkippingSection, subjectIndex != nil else { return }

        let (marker, content) = patterns.splittingListMarker(text)
        let current = unitIndex == nil ? preamble : segments
        let hasTopicSegment = current.contains { $0.level == .topic }
        let lineLength = layout == .visualLines ? text.count : nil
        let segment: Segment?

        switch style {
        case .listItem(let level):
            segment = Segment(text: content, level: level > 0 && hasTopicSegment ? .subtopic : .topic, lastLineLength: nil)
        case .heading, .body:
            switch marker {
            case .numbered:
                segment = Segment(text: content, level: .topic, lastLineLength: lineLength)
            case .nested:
                segment = Segment(text: content, level: hasTopicSegment ? .subtopic : .topic, lastLineLength: lineLength)
            case nil:
                if let last = current.last, continues(last, with: content) {
                    segment = nil
                    appendContinuation(content, lineLength: text.count)
                } else {
                    segment = Segment(text: content, level: .topic, lastLineLength: lineLength)
                }
            }
        }

        guard let segment else { return }
        if unitIndex == nil { preamble.append(segment) } else { segments.append(segment) }
    }

    /// Decides whether a visual line wraps on from the previous one or starts a new item.
    private func continues(_ segment: Segment, with nextLine: String) -> Bool {
        guard let length = segment.lastLineLength else { return false }
        guard let last = segment.text.last, last != ".", last != ";" else { return false }
        // The previous line clearly stops mid-phrase.
        if ",:-–&(".contains(last) { return true }
        let lastWord = segment.text.split(separator: " ").last.map { $0.lowercased() } ?? ""
        if Self.connectorWords.contains(lastWord) { return true }
        if nextLine.first?.isLowercase == true { return true }
        // Otherwise only a line that ran to (nearly) full width can have wrapped.
        return Double(length) >= Double(wrapWidth) * 0.85
    }

    private static let connectorWords: Set<String> = [
        "and", "or", "of", "the", "to", "in", "for", "with", "on", "by", "under", "against", "a", "an", "its", "their",
    ]

    private mutating func appendContinuation(_ text: String, lineLength: Int) {
        func join(_ segment: inout Segment) {
            let existing = segment.text
            segment.text = existing.hasSuffix("-") && !existing.hasSuffix(" -") ? existing + text : existing + " " + text
            segment.lastLineLength = lineLength
        }
        if unitIndex == nil {
            join(&preamble[preamble.count - 1])
        } else {
            join(&segments[segments.count - 1])
        }
    }

    private mutating func finishUnit() {
        defer { segments = [] }
        guard let semesterIndex, let subjectIndex, let unitIndex else { return }
        semesters[semesterIndex].subjects[subjectIndex].units[unitIndex].topics += makeTopics(from: segments)
    }

    private mutating func finishSubject() {
        finishUnit()
        defer {
            preamble = []
            unitIndex = nil
            lastUnitNumber = nil
        }
        guard let semesterIndex, let subjectIndex else { return }
        if semesters[semesterIndex].subjects[subjectIndex].units.isEmpty {
            let topics = makeTopics(from: preamble)
            if !topics.isEmpty {
                semesters[semesterIndex].subjects[subjectIndex].units.append(SyllabusUnit(title: nil, topics: topics))
            }
        }
    }

    private func makeTopics(from segments: [Segment]) -> [SyllabusTopic] {
        var topics: [SyllabusTopic] = []
        for segment in segments {
            switch segment.level {
            case .subtopic where !topics.isEmpty:
                let subtopic = segment.text.cleanedItem(patterns: patterns)
                if let subtopic { topics[topics.count - 1].subtopics.append(subtopic) }
            case .subtopic, .topic:
                topics += patterns.topics(fromParagraph: segment.text)
            }
        }
        return topics
    }
}

// MARK: - Patterns

/// Regular expressions for common syllabus layouts. Created per parse because `Regex`
/// values are not `Sendable`.
nonisolated struct SyllabusPatterns {
    struct UnitHeading {
        var title: String
        var number: Int?
        var inlineBody: String?
    }

    enum ListMarker { case numbered, nested }

    let pageNumber = #/(?:page\s*)?\d{1,4}(?:\s*(?:of|/)\s*\d{1,4})?|[-–—]\s*\d{1,4}\s*[-–—]/#
        .ignoresCase()

    let universityLabel = #/^(?:university|institution|institute)\s*(?:name)?\s*[:–—-]\s*(.+)$/#
        .ignoresCase().wordBoundaryKind(.simple)
    let strongInstitution = #/\b(?:university|universiti|vishwavidyalaya|vidyapeeth|vidyapith|institute\s+of)\b/#
        .ignoresCase().wordBoundaryKind(.simple)
    let weakInstitution = #/\b(?:college|institute|academy)\b/#
        .ignoresCase().wordBoundaryKind(.simple)

    let programmeLabel = #/^(?:programme|program|degree|name\s+of\s+the\s+programme)\s*(?:name|title)?\s*[:–—-]\s*(.+)$/#
        .ignoresCase().wordBoundaryKind(.simple)
    /// Case-sensitive so ordinary words like "me" or "be" never match.
    let degreeAbbreviation = #/\b(?:LL\.?\s?M|LL\.?\s?B|B\.?\s?A\.?\s?,?\s?LL\.?\s?B|BBA|B\.B\.A|M\.?B\.?A|B\.?\s?Tech|M\.?\s?Tech|B\.?\s?Sc|M\.?\s?Sc|B\.?\s?Com|M\.?\s?Com|M\.A\.|B\.A\.|M\.?C\.?A|B\.?C\.?A|Ph\.?\s?D)\b/#
        .wordBoundaryKind(.simple)
    let degreeWords = #/\b(?:bachelor\s+of|master\s+of|diploma\s+in|post\s*graduate\s+diploma)\b/#
        .ignoresCase().wordBoundaryKind(.simple)

    let semesterLeading = #/^(?:semester|sem\.?)\s*[-–—:.]?\s*(?:[ivx]{1,4}|\d{1,2}|one|two|three|four|five|six|seven|eight|nine|ten)\b/#
        .ignoresCase().wordBoundaryKind(.simple)
    let semesterTrailing = #/^(?:first|second|third|fourth|fifth|sixth|seventh|eighth|ninth|tenth|\d{1,2}(?:st|nd|rd|th)|[ivx]{1,4})\s+semester\b/#
        .ignoresCase().wordBoundaryKind(.simple)

    let codeThenTitle = #/^(?:course|subject|paper)\s*code\s*[:–—.-]?\s*([A-Za-z0-9][A-Za-z0-9./-]{1,14})\s+(?:course|subject|paper)?\s*(?:title|name)\s*[:–—.-]?\s*(.+)$/#
        .ignoresCase().wordBoundaryKind(.simple)
    let titleThenCode = #/^(?:course|subject|paper)\s*(?:title|name)\s*[:–—.-]?\s*(.+?)\s+(?:course|subject|paper)\s*code\s*[:–—.-]?\s*([A-Za-z0-9][A-Za-z0-9./-]{1,14})\b.*$/#
        .ignoresCase().wordBoundaryKind(.simple)
    let titleLabel = #/^(?:(?:course|subject|paper)\s*(?:title|name)|name\s+of\s+the\s+(?:course|subject|paper))\s*[:–—.-]?\s*(.*)$/#
        .ignoresCase().wordBoundaryKind(.simple)
    let codeLabel = #/^(?:course|subject|paper)\s*code\s*[:–—.-]?\s*(\S*)/#
        .ignoresCase().wordBoundaryKind(.simple)
    let paperHeading = #/^(paper\s*[-–—:]?\s*(?:[ivx]{1,5}|\d{1,2}))\b\s*[-–—:.)]?\s*(.+)$/#
        .ignoresCase().wordBoundaryKind(.simple)
    /// e.g. "21LLM101T Criminal Justice and Human Rights 4 0 0 4". Case-sensitive.
    let codedSubject = #/(\d{0,2}[A-Z]{2,6} ?-?\d{2,4}[A-Z]{0,2})\s*[-–—:.]?\s+([A-Za-z].+)/#
        .wordBoundaryKind(.simple)
    let creditColumns = #/(?:\s+\d{1,2}){3,5}\s*$|\s+L\s*[-/]?\s*T\s*[-/]?\s*P\s*[-/]?\s*C\b.*$/#

    let unitHeadingPattern = #/^(?:unit|module|chapter)\s*[-–—:.]?\s*([ivxlc]{1,6}|\d{1,2})\b/#
        .ignoresCase().wordBoundaryKind(.simple)
    let teachingHours = #/\s*[(\[]?\s*\d{1,3}\s*(?:hours?|hrs?\.?|periods?|lectures?|sessions?|L)\s*[)\]]?\s*$/#
        .ignoresCase().wordBoundaryKind(.simple)

    let strongSkipHeading = #/^(?:course\s*objectives?|course\s*outcomes?|learning\s*(?:outcomes?|objectives?)|course\s*learning\s*(?:outcomes?|rationale)|text\s*books?|reference\s*books?|suggested\s*readings?|further\s*readings?|recommended\s*(?:books|readings|texts)|books\s*recommended|bibliography|mode\s*of\s*evaluation|teaching\s*(?:methodology|methods?)|pedagogy|assessment\s*(?:pattern|scheme|methods?)|evaluation\s*(?:pattern|scheme))\b/#
        .ignoresCase().wordBoundaryKind(.simple)
    let weakSkipHeading = #/(?:references?|readings?|objectives?|outcomes?|assessment|evaluation|books|text|resources)\s*:?/#
        .ignoresCase()
    let outcomeCode = #/^(?:CO|PO|PSO)\s?\d{1,2}\b/#
        .wordBoundaryKind(.simple)
    let ignorableLine = #/^(?:L\s*[-/]?\s*T\s*[-/]?\s*P\s*[-/]?\s*C|credits?\s*[:\d]|contact\s*hours|hours\s*per\s*week|total\s*(?:hours|periods|credits)\b|\(?\d{1,3}\s*(?:hours?|hrs?\.?|periods?|lectures?)\)?$)/#
        .ignoresCase().wordBoundaryKind(.simple)

    let recognisedHeadingNumeral = #/(UNIT|Unit|MODULE|Module|SEMESTER|Semester)\s*[-–—:.]?\s*([IVXl1|]{1,5})(?=$|[\s\-–—:.])/#

    let organisationalUnit = #/\b(?:school|faculty|department|centre|center|college|university|institute)\b/#
        .ignoresCase().wordBoundaryKind(.simple)
    let mergedUppercaseHeading = #/(?:UNIT|MODULE|SEMESTER)\s*[-–—:.]?\s*(?:[IVXLC]{1,6}|\d{1,2})\b/#
        .wordBoundaryKind(.simple)
    let mergedTitleCaseHeading = #/(?:Unit|Module|Chapter|Semester)\s*[-–—:.]?\s*(?:[IVXLC]{1,6}|\d{1,2})\b/#
        .wordBoundaryKind(.simple)
    let mergedSubjectLabel = #/(?:course|subject|paper)\s*(?:code|title|name)\s*[:–—-]/#
        .ignoresCase().wordBoundaryKind(.simple)
    /// Case-sensitive so prose such as "meets the course objectives" is left alone.
    let mergedObjectivesHeading = #/(?:Course|COURSE|Learning|LEARNING)\s+(?:Objectives?|OBJECTIVES?|Outcomes?|OUTCOMES?)\b/#
        .wordBoundaryKind(.simple)
    let mergedReadingHeading = #/(?:text\s*books?|reference\s*books?|references|suggested\s*readings?|further\s*readings?|bibliography)\b/#
        .ignoresCase().wordBoundaryKind(.simple)

    let numberedMarker = #/^(?:\d{1,2}[.)]|\(\d{1,2}\))\s+/#
    let nestedMarker = #/^(?:\d{1,2}(?:\.\d{1,2})+[.)]?|[a-z][.)]|\([a-z]\)|\((?:i|ii|iii|iv|v|vi|vii|viii|ix|x)\)|(?:i|ii|iii|iv|v|vi|vii|viii|ix|x)[.)]|[*-])\s+|^[•●▪◦‣∙·➢➤►✓]\s*/#

    // MARK: Classification

    func isSemesterHeading(_ line: String) -> Bool {
        guard line.count <= 70 else { return false }
        return line.firstMatch(of: semesterLeading) != nil || line.firstMatch(of: semesterTrailing) != nil
    }

    func isIgnorable(_ line: String) -> Bool {
        line.firstMatch(of: ignorableLine) != nil
    }

    func isSectionToSkip(_ line: String) -> Bool {
        if line.firstMatch(of: strongSkipHeading) != nil { return true }
        if line.firstMatch(of: outcomeCode) != nil { return true }
        return line.wholeMatch(of: weakSkipHeading) != nil
    }

    func strippingCreditColumns(_ title: String) -> String {
        title.replacing(creditColumns, with: "").trimmingTitlePunctuation
    }

    func unitHeading(in line: String) -> UnitHeading? {
        guard let match = line.firstMatch(of: unitHeadingPattern) else { return nil }
        let number = Int(match.output.1) ?? Int(romanNumeral: String(match.output.1))
        let label = String(line[..<match.range.upperBound])
        let rest = String(line[match.range.upperBound...])
            .replacing(teachingHours, with: "")
            .trimmingLeadingSeparators

        guard !rest.isEmpty else {
            return UnitHeading(title: label.trimmingTitlePunctuation, number: number, inlineBody: nil)
        }

        // Prefix of `line` up to (but excluding) the given suffix of `rest`.
        func title(excluding body: String) -> String {
            let full = line.replacing(teachingHours, with: "")
            guard let range = full.range(of: body, options: .backwards) else { return label.trimmingTitlePunctuation }
            return String(full[..<range.lowerBound]).trimmingTitlePunctuation
        }

        // "UNIT I – INTRODUCTION: meaning, scope" → title before the first separator.
        for separator in [": ", " – ", " — ", " - ", ":"] {
            if let range = rest.range(of: separator) {
                let name = rest[..<range.lowerBound]
                let body = String(rest[range.upperBound...]).trimmingCharacters(in: .whitespaces)
                if (1...70).contains(name.count), !body.isEmpty {
                    return UnitHeading(title: title(excluding: String(rest[range.lowerBound...])), number: number, inlineBody: body)
                }
            }
        }

        // "UNIT I INTRODUCTION Meaning and scope…" → the capitalised run is the title.
        let words = rest.split(separator: " ")
        let capitalRun = words.prefix { word in
            let letters = word.filter(\.isLetter)
            return word == "&" || (!letters.isEmpty && letters.allSatisfy(\.isUppercase))
        }
        if !capitalRun.isEmpty, capitalRun.count < words.count,
           capitalRun.contains(where: { $0.filter(\.isLetter).count >= 3 }) {
            let body = words.dropFirst(capitalRun.count).joined(separator: " ")
            return UnitHeading(title: title(excluding: body), number: number, inlineBody: body)
        }

        if rest.count <= 90, !rest.contains(";") {
            return UnitHeading(title: line.replacing(teachingHours, with: "").trimmingTitlePunctuation, number: number, inlineBody: nil)
        }
        return UnitHeading(title: label.trimmingTitlePunctuation, number: number, inlineBody: rest)
    }

    /// Starts the programme at its degree when a faculty or school name precedes it on the
    /// same line, e.g. "School of Legal Studies LL.M. (Criminal Law)" → "LL.M. (Criminal Law)".
    func programmeName(in line: String) -> String {
        let starts = [line.firstMatch(of: degreeAbbreviation)?.range.lowerBound,
                      line.firstMatch(of: degreeWords)?.range.lowerBound].compactMap(\.self)
        guard let start = starts.min(), start > line.startIndex else { return line }
        let prefix = line[..<start]
        guard prefix.contains(organisationalUnit) else { return line }
        return String(line[start...])
    }

    /// OCR often reads the Roman numeral "I" as "|", "l" or "1" ("UNIT I|" for "UNIT II").
    /// Only the numeral directly after a unit or semester keyword is corrected.
    func correctingRecognisedNumerals(_ line: String) -> String {
        guard let match = line.prefixMatch(of: recognisedHeadingNumeral) else { return line }
        let numeral = match.output.2
        guard numeral.contains(where: { "IVX".contains($0) }),
              numeral.contains(where: { "|l1".contains($0) }) else { return line }
        let corrected = String(numeral.map { "|l1".contains($0) ? "I" : $0 })
        return line.replacingCharacters(in: numeral.startIndex..<numeral.endIndex, with: corrected)
    }

    /// Splits a line before headings that PDFKit merged into it.
    func splittingMergedHeadings(_ line: String) -> [String] {
        var splitPoints: [String.Index] = []

        func addSplits<Output>(_ regex: Regex<Output>, requiringClauseEnd: Bool) {
            for range in line.ranges(of: regex) where range.lowerBound > line.startIndex {
                let before = line[..<range.lowerBound]
                guard before.last?.isWhitespace == true else { continue }
                if requiringClauseEnd {
                    guard let last = before.last(where: { !$0.isWhitespace }), ".;:)".contains(last) else { continue }
                }
                splitPoints.append(range.lowerBound)
            }
        }

        addSplits(mergedUppercaseHeading, requiringClauseEnd: false)
        addSplits(mergedSubjectLabel, requiringClauseEnd: false)
        addSplits(mergedObjectivesHeading, requiringClauseEnd: false)
        addSplits(mergedTitleCaseHeading, requiringClauseEnd: true)
        addSplits(mergedReadingHeading, requiringClauseEnd: true)

        guard !splitPoints.isEmpty else { return [line] }
        var pieces: [String] = []
        var start = line.startIndex
        for point in Set(splitPoints).sorted() {
            pieces.append(String(line[start..<point]).trimmingCharacters(in: .whitespaces))
            start = point
        }
        pieces.append(String(line[start...]).trimmingCharacters(in: .whitespaces))
        return pieces.filter { !$0.isEmpty }
    }

    func splittingListMarker(_ line: String) -> (ListMarker?, String) {
        if let match = line.prefixMatch(of: numberedMarker) {
            return (.numbered, String(line[match.range.upperBound...]))
        }
        if let match = line.prefixMatch(of: nestedMarker) {
            let rest = String(line[match.range.upperBound...]).trimmingCharacters(in: .whitespaces)
            if !rest.isEmpty { return (.nested, rest) }
        }
        return (nil, line)
    }

    // MARK: Topic splitting

    /// Splits a paragraph of syllabus prose into topics, keeping the document's wording.
    ///
    /// - `;`, sentence breaks and spaced dashes separate topics.
    /// - A short heading followed by `:` becomes a topic whose list items are subtopics.
    func topics(fromParagraph paragraph: String) -> [SyllabusTopic] {
        var topics: [SyllabusTopic] = []
        for clause in paragraph.splitIntoClauses() {
            if let colon = clause.firstIndex(of: ":") {
                let head = String(clause[..<colon])
                let tail = String(clause[clause.index(after: colon)...])
                if let headTitle = head.cleanedItem(patterns: self), head.count <= 80,
                   !tail.trimmingCharacters(in: .whitespaces).isEmpty {
                    let subtopics = tail.splitIntoListItems().compactMap { $0.cleanedItem(patterns: self) }
                    topics.append(SyllabusTopic(title: headTitle, subtopics: subtopics))
                    continue
                }
            }
            for piece in clause.splitOnSpacedDashes() {
                if let title = piece.cleanedItem(patterns: self) {
                    topics.append(SyllabusTopic(title: title, subtopics: []))
                }
            }
        }
        return topics
    }
}

// MARK: - String helpers

private nonisolated extension String {
    var normalisedWhitespace: String {
        precomposedStringWithCompatibilityMapping
            .split(whereSeparator: { $0.isWhitespace })
            .joined(separator: " ")
    }

    var wordCount: Int { split(separator: " ").count }

    /// Key for matching running headers regardless of page numbers.
    var headerKey: String { lowercased().filter { $0.isLetter } }

    /// Key for matching the same heading written with different punctuation or case.
    var comparisonKey: String { lowercased().filter { $0.isLetter || $0.isNumber } }

    var trimmingTitlePunctuation: String {
        trimmingCharacters(in: CharacterSet.whitespaces.union(CharacterSet(charactersIn: ".,;:–—-|")))
    }

    var trimmingLeadingSeparators: String {
        String(drop { $0.isWhitespace || ":.–—-|".contains($0) })
    }

    /// Subject titles are mostly capitalised words, which separates them from prose.
    var looksLikeTitle: Bool {
        let minorWords: Set<String> = ["of", "and", "the", "in", "for", "to", "on", "with", "&", "a", "an", "under"]
        let words = split(separator: " ").map(String.init).filter { $0.contains(where: \.isLetter) }
        guard words.count >= 2, first?.isLetter == true else { return false }
        let significant = words.filter { !minorWords.contains($0.lowercased()) }
        guard !significant.isEmpty else { return false }
        let capitalised = significant.count(where: { $0.first?.isUppercase == true })
        return Double(capitalised) / Double(significant.count) >= 0.6
    }

    /// Splits on semicolons and sentence breaks such as "…of India. The…".
    func splitIntoClauses() -> [String] {
        var clauses: [String] = []
        var current = ""
        let characters = Array(self)
        for (index, character) in characters.enumerated() {
            if character == ";" {
                clauses.append(current)
                current = ""
                continue
            }
            current.append(character)
            if character == ".", index + 2 < characters.count, characters[index + 1] == " ",
               characters[index + 2].isUppercase {
                let previousWord = current.dropLast().reversed().prefix { $0.isLetter }
                if previousWord.count >= 4 {
                    clauses.append(current)
                    current = ""
                }
            }
        }
        clauses.append(current)
        return clauses
    }

    func splitOnSpacedDashes() -> [String] {
        replacing(" — ", with: " – ").replacing(" - ", with: " – ").components(separatedBy: " – ")
    }

    /// Splits a list after a colon on commas, semicolons and spaced dashes, but not on
    /// commas that precede a number or citation, e.g. "Sections 299, 300".
    func splitIntoListItems() -> [String] {
        var items: [String] = []
        for piece in splitOnSpacedDashes() {
            var current = ""
            let characters = Array(piece)
            for (index, character) in characters.enumerated() {
                if character == "," {
                    let next = characters[(index + 1)...].first { !$0.isWhitespace }
                    if let next, !next.isNumber, next != "(" {
                        items.append(current)
                        current = ""
                        continue
                    }
                }
                current.append(character)
            }
            items.append(current)
        }
        return items
    }

    /// Trims list markers and punctuation. Returns `nil` for fragments without content.
    func cleanedItem(patterns: SyllabusPatterns) -> String? {
        var text = trimmingCharacters(in: .whitespaces)
        text = patterns.splittingListMarker(text).1
        text = text.trimmingTitlePunctuation
        guard text.count(where: \.isLetter) >= 2 else { return nil }
        if text.wholeMatch(of: patterns.teachingHours) != nil || patterns.isIgnorable(text) { return nil }
        return text
    }
}

private nonisolated extension Int {
    init?(romanNumeral: String) {
        let values: [Character: Int] = ["i": 1, "v": 5, "x": 10, "l": 50, "c": 100]
        var total = 0
        var previous = 0
        for character in romanNumeral.lowercased().reversed() {
            guard let value = values[character] else { return nil }
            total += value < previous ? -value : value
            previous = Swift.max(previous, value)
        }
        guard total > 0 else { return nil }
        self = total
    }
}
