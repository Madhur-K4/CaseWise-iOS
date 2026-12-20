import CoreGraphics
import Foundation
import PDFKit

/// Pulls text out of a validated syllabus document using PDFKit, the DOCX reader or Vision.
nonisolated struct DocumentTextExtractor: Sendable {
    /// Pages with fewer embedded characters than this are treated as scanned images.
    static let minimumEmbeddedCharactersPerPage = 24

    var recognizer = TextRecognizer()

    func extract(from document: SyllabusDocument) async throws -> ExtractedText {
        let text: ExtractedText
        switch document.format {
        case .pdf:
            text = try await extractPDF(document.data)
        case .docx:
            text = try DOCXTextExtractor.extract(from: document.data)
        case .scan:
            text = try await extractScannedPages(document.scannedPages)
        case .doc:
            throw SyllabusImportError.legacyWordDocument
        }
        guard text.hasText else { throw SyllabusImportError.noTextFound }
        return text
    }

    // MARK: - PDF

    private func extractPDF(_ data: Data) async throws -> ExtractedText {
        guard let pdf = PDFDocument(data: data) else { throw SyllabusImportError.invalidPDF }
        if pdf.isLocked && !pdf.unlock(withPassword: "") { throw SyllabusImportError.passwordProtectedPDF }

        var lines: [ExtractedText.Line] = []
        var embeddedPages = 0
        var recognisedPages = 0

        for index in 0..<pdf.pageCount {
            try Task.checkCancellation()
            guard let page = pdf.page(at: index) else { continue }

            let embedded = page.string ?? ""
            let characterCount = embedded.count(where: { !$0.isWhitespace })
            if characterCount >= Self.minimumEmbeddedCharactersPerPage {
                embeddedPages += 1
                lines += embedded
                    .components(separatedBy: .newlines)
                    .map { ExtractedText.Line(text: $0, page: index) }
            } else if let image = Self.render(page) {
                recognisedPages += 1
                lines += try await recognizer.recognizeLines(in: image)
                    .map { ExtractedText.Line(text: $0, page: index) }
            }
        }

        let method: SyllabusExtractionMethod = switch (embeddedPages > 0, recognisedPages > 0) {
        case (true, true): .mixed
        case (false, true): .textRecognition
        default: .embeddedText
        }
        return ExtractedText(lines: lines, layout: .visualLines, pageCount: pdf.pageCount, method: method)
    }

    /// Renders a PDF page into a bitmap suitable for OCR, honouring page rotation.
    private static func render(_ page: PDFPage) -> CGImage? {
        let bounds = page.bounds(for: .mediaBox)
        let isRotated = page.rotation % 180 != 0
        let pageSize = isRotated ? CGSize(width: bounds.height, height: bounds.width) : bounds.size
        guard pageSize.width > 0, pageSize.height > 0 else { return nil }

        let scale = min(3, 2_400 / max(pageSize.width, pageSize.height))
        let width = Int(pageSize.width * scale)
        let height = Int(pageSize.height * scale)

        guard let context = CGContext(
            data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
        ) else { return nil }

        context.setFillColor(CGColor(gray: 1, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        context.scaleBy(x: scale, y: scale)
        page.transform(context, for: .mediaBox)
        page.draw(with: .mediaBox, to: context)
        return context.makeImage()
    }

    // MARK: - Scans

    private func extractScannedPages(_ pages: [Data]) async throws -> ExtractedText {
        guard !pages.isEmpty else { throw SyllabusImportError.scanFailed }
        var lines: [ExtractedText.Line] = []
        for (index, page) in pages.enumerated() {
            try Task.checkCancellation()
            lines += try await recognizer.recognizeLines(inImageData: page)
                .map { ExtractedText.Line(text: $0, page: index) }
        }
        return ExtractedText(lines: lines, layout: .visualLines, pageCount: pages.count, method: .textRecognition)
    }
}

/// Runs the full import pipeline off the main actor.
nonisolated enum SyllabusImporter {
    @concurrent
    static func importSyllabus(from document: SyllabusDocument) async throws -> Syllabus {
        let text = try await DocumentTextExtractor().extract(from: document)
        let outline = SyllabusParser().parse(text)
        guard !outline.semesters.isEmpty else { throw SyllabusImportError.noStructureFound }

        return Syllabus(
            university: outline.university,
            programme: outline.programme,
            semesters: outline.semesters,
            source: SyllabusSourceDocument(
                originalFileName: document.fileName,
                format: document.format,
                byteCount: document.byteCount,
                pageCount: text.pageCount ?? document.pageCount,
                extractionMethod: text.method,
                storedFileName: nil
            )
        )
    }
}
