import Foundation

/// Plain text pulled from a syllabus document, before it is organised into a hierarchy.
nonisolated struct ExtractedText: Sendable, Hashable {
    nonisolated enum Layout: Sendable, Hashable {
        /// Each line is a complete paragraph (DOCX).
        case paragraphs
        /// Each line is a visual line that may wrap mid-sentence (PDF text, OCR).
        case visualLines
    }

    nonisolated enum Style: Sendable, Hashable {
        case body
        /// A Word heading style; level 1 is the highest.
        case heading(level: Int)
        /// A Word numbered or bulleted list item; level 0 is the outermost.
        case listItem(level: Int)
    }

    nonisolated struct Line: Sendable, Hashable {
        var text: String
        /// Zero-based page index, when known.
        var page: Int?
        var style: Style = .body
    }

    var lines: [Line]
    var layout: Layout
    var pageCount: Int?
    var method: SyllabusExtractionMethod

    var hasText: Bool {
        lines.contains { !$0.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    }
}
