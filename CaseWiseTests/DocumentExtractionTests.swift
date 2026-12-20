import Foundation
import Testing
@testable import com_srmist_casewise

@Suite("Document import and extraction")
struct DocumentExtractionTests {
    // MARK: Formats

    @Test("DOCX: paragraphs are read with Compression + XMLParser and fully organised")
    func docxImport() async throws {
        let data = try Fixtures.data(named: "sample-syllabus", extension: "docx")
        let document = try SyllabusDocumentLoader.makeDocument(fileName: "sample-syllabus.docx", format: .docx, data: data)

        let text = try await DocumentTextExtractor().extract(from: document)
        #expect(text.layout == .paragraphs)
        #expect(text.lines.first?.text == "EXAMPLE UNIVERSITY OF LAW")

        let syllabus = try await SyllabusImporter.importSyllabus(from: document)
        try SampleExpectations.verifyFull(outline(of: syllabus))
        #expect(syllabus.source.format == .docx)
        #expect(syllabus.source.extractionMethod == .embeddedText)
    }

    @Test("PDF with normal line spacing: full hierarchy including subtopics")
    func generatedPDFImport() async throws {
        let data = Fixtures.makeTextPDF(lines: Fixtures.sampleLines)
        let document = try SyllabusDocumentLoader.makeDocument(fileName: "syllabus.pdf", format: .pdf, data: data)

        let syllabus = try await SyllabusImporter.importSyllabus(from: document)
        try SampleExpectations.verifyFull(outline(of: syllabus))
        #expect(syllabus.source.extractionMethod == .embeddedText)
        #expect(syllabus.source.pageCount == 1)
    }

    @Test("PDF with tightly spaced lines (PDFKit merges them): structure is still recovered")
    func tightPDFImport() async throws {
        let data = try Fixtures.data(named: "sample-syllabus", extension: "pdf")
        let document = try SyllabusDocumentLoader.makeDocument(fileName: "sample-syllabus.pdf", format: .pdf, data: data)

        let syllabus = try await SyllabusImporter.importSyllabus(from: document)
        try SampleExpectations.verifyStructure(outline(of: syllabus))
    }

    @Test("Scanned pages are combined into a PDF and read with Vision OCR")
    func scannedPagesImport() async throws {
        let pdf = Fixtures.makeTextPDF(lines: Fixtures.sampleLines, fontSize: 13, maxCharactersPerLine: 70)
        let pages = Fixtures.pageImages(fromPDF: pdf)
        try #require(!pages.isEmpty)

        let document = try await SyllabusDocumentLoader.makeScannedDocument(pages: pages)
        #expect(document.format == .scan)
        #expect(document.pageCount == pages.count)
        #expect(document.byteCount <= SyllabusFileFormat.maximumByteCount)

        let syllabus = try await SyllabusImporter.importSyllabus(from: document)
        #expect(syllabus.source.extractionMethod == .textRecognition)
        #expect(syllabus.semesters.compactMap(\.title) == ["SEMESTER I", "SEMESTER II"])
        #expect(syllabus.subjects.compactMap(\.code) == ["LLM101", "LLM102", "LLM201"])
        #expect(syllabus.subjects.map(\.units.count) == [2, 2, 2])
        #expect(syllabus.subjects[2].units.map(\.title) == ["UNIT I - CYBER CRIMES", "UNIT II - DIGITAL EVIDENCE"])
    }

    @Test("Image-only PDF pages fall back to OCR")
    func imageOnlyPDFUsesOCR() async throws {
        let pdf = Fixtures.makeTextPDF(lines: Fixtures.sampleLines, fontSize: 13, maxCharactersPerLine: 70)
        let scan = try await SyllabusDocumentLoader.makeScannedDocument(pages: Fixtures.pageImages(fromPDF: pdf))
        let imagePDF = try SyllabusDocumentLoader.makeDocument(fileName: "scan.pdf", format: .pdf, data: scan.data)

        let text = try await DocumentTextExtractor().extract(from: imagePDF)
        #expect(text.method == .textRecognition)
        #expect(text.lines.contains { $0.text.contains("SEMESTER") })
    }

    // MARK: Validation

    @Test("Legacy DOC files are selectable but clearly rejected")
    func rejectsLegacyDOC() async throws {
        #expect(throws: SyllabusImportError.legacyWordDocument) {
            try SyllabusDocumentLoader.makeDocument(fileName: "old.doc", format: .doc, data: Data([0xD0, 0xCF, 0x11, 0xE0]))
        }
        let url = try temporaryFile(named: "old.doc", contents: Data([0xD0, 0xCF, 0x11, 0xE0]))
        await #expect(throws: SyllabusImportError.legacyWordDocument) {
            try await SyllabusDocumentLoader.loadFile(at: url)
        }
        #expect(SyllabusFileFormat.importableContentTypes.contains(SyllabusFileFormat.docType))
    }

    @Test("Files over 10 MB are rejected before being read")
    func rejectsOversizedFiles() async throws {
        let oversized = Data(count: SyllabusFileFormat.maximumByteCount + 1)
        #expect(throws: SyllabusImportError.fileTooLarge(byteCount: oversized.count)) {
            try SyllabusDocumentLoader.makeDocument(fileName: "big.pdf", format: .pdf, data: oversized)
        }
        let url = try temporaryFile(named: "big.pdf", contents: oversized)
        await #expect(throws: SyllabusImportError.fileTooLarge(byteCount: oversized.count)) {
            try await SyllabusDocumentLoader.loadFile(at: url)
        }
    }

    @Test("A file of exactly 10 MB passes the size check")
    func acceptsLimitSizedDOCX() throws {
        var data = Data([0x50, 0x4B, 0x03, 0x04])
        data.append(Data(count: SyllabusFileFormat.maximumByteCount - data.count))
        let document = try SyllabusDocumentLoader.makeDocument(fileName: "limit.docx", format: .docx, data: data)
        #expect(document.byteCount == SyllabusFileFormat.maximumByteCount)
    }

    @Test("Unsupported, empty and damaged files produce clear errors")
    func rejectsInvalidFiles() async throws {
        let text = try temporaryFile(named: "notes.txt", contents: Data("hello".utf8))
        await #expect(throws: SyllabusImportError.unsupportedFormat(fileExtension: "txt")) {
            try await SyllabusDocumentLoader.loadFile(at: text)
        }
        #expect(throws: SyllabusImportError.emptyFile) {
            try SyllabusDocumentLoader.makeDocument(fileName: "empty.pdf", format: .pdf, data: Data())
        }
        #expect(throws: SyllabusImportError.invalidPDF) {
            try SyllabusDocumentLoader.makeDocument(fileName: "bad.pdf", format: .pdf, data: Data("not a pdf".utf8))
        }
        #expect(throws: SyllabusImportError.invalidDOCX) {
            try SyllabusDocumentLoader.makeDocument(fileName: "bad.docx", format: .docx, data: Data("not a zip".utf8))
        }
        // A ZIP header without a valid archive behind it.
        let truncated = SyllabusDocument(fileName: "t.docx", format: .docx, data: Data([0x50, 0x4B, 0x03, 0x04, 0, 0]), scannedPages: [], pageCount: nil)
        await #expect(throws: SyllabusImportError.invalidDOCX) {
            try await DocumentTextExtractor().extract(from: truncated)
        }
    }

    @Test("Documents without syllabus structure are reported, not saved")
    func rejectsNonSyllabus() async throws {
        let data = Fixtures.makeTextPDF(lines: ["Dear student,", "Your library card is ready for collection."])
        let document = try SyllabusDocumentLoader.makeDocument(fileName: "letter.pdf", format: .pdf, data: data)
        await #expect(throws: SyllabusImportError.noStructureFound) {
            try await SyllabusImporter.importSyllabus(from: document)
        }
    }

    @Test("Error messages explain what to do")
    func errorMessages() {
        #expect(SyllabusImportError.legacyWordDocument.errorDescription?.contains("DOCX or PDF") == true)
        #expect(SyllabusImportError.fileTooLarge(byteCount: 12_000_000).errorDescription?.contains("10 MB") == true)
    }

    // MARK: Helpers

    private func outline(of syllabus: Syllabus) -> SyllabusOutline {
        SyllabusOutline(university: syllabus.university, programme: syllabus.programme, semesters: syllabus.semesters)
    }

    private func temporaryFile(named name: String, contents: Data) throws -> URL {
        let directory = URL.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let url = directory.appending(path: name)
        try contents.write(to: url)
        return url
    }
}
