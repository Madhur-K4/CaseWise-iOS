import Foundation

/// Extracts paragraphs from a DOCX file's `word/document.xml`, keeping Word heading and
/// list levels as hints for the syllabus hierarchy.
nonisolated enum DOCXTextExtractor {
    static func extract(from data: Data) throws -> ExtractedText {
        let xml: Data
        do {
            xml = try ZipArchiveReader(data: data).contents(of: "word/document.xml")
        } catch {
            throw SyllabusImportError.invalidDOCX
        }

        let handler = DocumentXMLHandler()
        let parser = XMLParser(data: xml)
        parser.delegate = handler
        parser.shouldProcessNamespaces = false
        parser.shouldResolveExternalEntities = false
        guard parser.parse() else { throw SyllabusImportError.invalidDOCX }

        return ExtractedText(lines: handler.lines, layout: .paragraphs, pageCount: nil, method: .embeddedText)
    }
}

/// SAX handler for WordprocessingML. Used synchronously on a single task.
private nonisolated final class DocumentXMLHandler: NSObject, XMLParserDelegate {
    private(set) var lines: [ExtractedText.Line] = []

    private var paragraphText = ""
    private var headingLevel: Int?
    private var listLevel: Int?
    private var hasNumbering = false
    private var isInTextRun = false
    private var paragraphDepth = 0

    func parser(
        _ parser: XMLParser,
        didStartElement elementName: String,
        namespaceURI: String?,
        qualifiedName: String?,
        attributes: [String: String] = [:]
    ) {
        switch elementName {
        case "w:p":
            paragraphDepth += 1
            if paragraphDepth == 1 { resetParagraph() }
        case "w:t":
            isInTextRun = true
        case "w:tab", "w:ptab":
            paragraphText += "\t"
        case "w:br", "w:cr":
            paragraphText += " "
        case "w:noBreakHyphen":
            paragraphText += "-"
        case "w:pStyle":
            headingLevel = Self.headingLevel(fromStyle: attributes["w:val"])
        case "w:numPr":
            hasNumbering = true
        case "w:ilvl":
            listLevel = attributes["w:val"].flatMap(Int.init)
        case "w:outlineLvl":
            if headingLevel == nil, let level = attributes["w:val"].flatMap(Int.init), level < 9 {
                headingLevel = level + 1
            }
        default:
            break
        }
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) {
        if isInTextRun { paragraphText += string }
    }

    func parser(
        _ parser: XMLParser,
        didEndElement elementName: String,
        namespaceURI: String?,
        qualifiedName: String?
    ) {
        switch elementName {
        case "w:t":
            isInTextRun = false
        case "w:p":
            paragraphDepth -= 1
            if paragraphDepth == 0 { finishParagraph() }
        default:
            break
        }
    }

    private func resetParagraph() {
        paragraphText = ""
        headingLevel = nil
        listLevel = nil
        hasNumbering = false
    }

    private func finishParagraph() {
        let text = paragraphText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        let style: ExtractedText.Style
        if let headingLevel {
            style = .heading(level: headingLevel)
        } else if hasNumbering {
            style = .listItem(level: listLevel ?? 0)
        } else {
            style = .body
        }
        lines.append(.init(text: text, page: nil, style: style))
    }

    /// Recognises built-in "Heading1"…"Heading9" and "Title" style identifiers.
    private static func headingLevel(fromStyle style: String?) -> Int? {
        guard let style = style?.lowercased() else { return nil }
        if style == "title" { return 1 }
        guard style.hasPrefix("heading") else { return nil }
        return Int(style.dropFirst("heading".count)).map { min(max($0, 1), 9) }
    }
}
