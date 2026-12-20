import Foundation
import PDFKit
import UIKit
@testable import com_srmist_casewise

private final class BundleToken {}

enum Fixtures {
    static var bundle: Bundle { Bundle(for: BundleToken.self) }

    static func data(named name: String, extension fileExtension: String) throws -> Data {
        let url = bundle.url(forResource: name, withExtension: fileExtension)
            ?? bundle.url(forResource: name, withExtension: fileExtension, subdirectory: "Fixtures")
        guard let url else { throw CocoaError(.fileNoSuchFile) }
        return try Data(contentsOf: url)
    }

    /// The sample syllabus used across tests. Fictional; not any real university's syllabus.
    static let sampleLines: [String] = [
        "EXAMPLE UNIVERSITY OF LAW",
        "School of Legal Studies",
        "LL.M. (Criminal Law and Criminal Justice)",
        "Syllabus - Regulations 2024",
        "",
        "SEMESTER I",
        "",
        "Course Code: LLM101 Course Title: Criminal Justice and Human Rights",
        "Course Objectives",
        "To introduce students to the rights of the accused.",
        "UNIT I - INTRODUCTION (12 Hours)",
        "Concept of Human Rights; Historical Development of Human Rights; International Bill of Rights.",
        "UNIT II - RIGHTS OF THE ACCUSED",
        "Rights during Investigation: Right to Silence, Right to Counsel, Protection against Self-Incrimination",
        "Fair Trial; Speedy Trial.",
        "Text Books",
        "1. A. Author, Human Rights and Criminal Justice, 2019.",
        "",
        "Course Code: LLM102 Course Title: Criminology, Penology and Victimology",
        "UNIT I - CRIMINOLOGY",
        "Meaning, Nature and Scope of Criminology; Schools of Criminology.",
        "UNIT II - PENOLOGY",
        "Theories of Punishment: Retributive, Deterrent, Reformative",
        "",
        "SEMESTER II",
        "",
        "LLM201 Cyber Crimes and Cyber Forensics",
        "UNIT I - CYBER CRIMES",
        "Hacking; Identity Theft; Cyber Stalking.",
        "UNIT II - DIGITAL EVIDENCE",
        "Collection of Digital Evidence; Admissibility of Electronic Records.",
        "References",
        "1. B. Author, Cyber Law, 2020.",
    ]

    static func paragraphs(_ lines: [String]) -> ExtractedText {
        ExtractedText(
            lines: lines.filter { !$0.isEmpty }.map { .init(text: $0) },
            layout: .paragraphs,
            pageCount: nil,
            method: .embeddedText
        )
    }

    static func visualLines(_ lines: [String], page: Int? = 0, pageCount: Int? = 1) -> ExtractedText {
        ExtractedText(lines: lines.map { .init(text: $0, page: page) }, layout: .visualLines, pageCount: pageCount, method: .embeddedText)
    }

    /// A text PDF with ordinary line spacing, wrapping long lines at word boundaries.
    static func makeTextPDF(lines: [String], fontSize: CGFloat = 11, maxCharactersPerLine: Int = 80) -> Data {
        let pageRect = CGRect(x: 0, y: 0, width: 612, height: 792)
        let font = UIFont.systemFont(ofSize: fontSize)
        let lineHeight = fontSize * 1.6
        let renderer = UIGraphicsPDFRenderer(bounds: pageRect)
        return renderer.pdfData { context in
            context.beginPage()
            var y: CGFloat = 48
            for line in lines.flatMap({ wrap($0, width: maxCharactersPerLine) }) {
                if y > pageRect.height - 60 {
                    context.beginPage()
                    y = 48
                }
                (line as NSString).draw(at: CGPoint(x: 48, y: y), withAttributes: [.font: font, .foregroundColor: UIColor.black])
                y += line.isEmpty ? lineHeight / 2 : lineHeight
            }
        }
    }

    /// Renders each page of a PDF to PNG, simulating photographed or scanned pages.
    static func pageImages(fromPDF data: Data, scale: CGFloat = 2.5) -> [Data] {
        guard let pdf = PDFDocument(data: data) else { return [] }
        return (0..<pdf.pageCount).compactMap { index in
            guard let page = pdf.page(at: index) else { return nil }
            let bounds = page.bounds(for: .mediaBox)
            let size = CGSize(width: bounds.width * scale, height: bounds.height * scale)
            return page.thumbnail(of: size, for: .mediaBox).pngData()
        }
    }

    private static func wrap(_ line: String, width: Int) -> [String] {
        guard line.count > width else { return [line] }
        var result: [String] = []
        var current = ""
        for word in line.split(separator: " ") {
            if current.count + word.count + 1 > width, !current.isEmpty {
                result.append(current)
                current = String(word)
            } else {
                current = current.isEmpty ? String(word) : current + " " + word
            }
        }
        if !current.isEmpty { result.append(current) }
        return result
    }
}

extension Syllabus {
    static func sample(fileName: String = "sample.pdf", university: String? = "Example University") -> Syllabus {
        Syllabus(
            university: university,
            programme: "LL.M.",
            semesters: [SyllabusSemester(title: "SEMESTER I", subjects: [
                SyllabusSubject(code: "LLM101", title: "Criminal Justice", units: [
                    SyllabusUnit(title: "UNIT I", topics: [SyllabusTopic(title: "Concept", subtopics: ["Meaning"])]),
                ]),
            ])],
            source: SyllabusSourceDocument(
                originalFileName: fileName, format: .pdf, byteCount: 4, pageCount: 1,
                extractionMethod: .embeddedText, storedFileName: nil
            )
        )
    }
}

extension SyllabusDocument {
    static func sample(bytes: Data = Data("%PDF".utf8)) -> SyllabusDocument {
        SyllabusDocument(fileName: "sample.pdf", format: .pdf, data: bytes, scannedPages: [], pageCount: 1)
    }
}
