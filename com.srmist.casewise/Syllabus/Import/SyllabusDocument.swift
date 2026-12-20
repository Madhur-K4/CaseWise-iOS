import Foundation
import PDFKit
import UIKit
import UniformTypeIdentifiers

/// A validated syllabus document chosen by the student, held in memory until it is saved.
nonisolated struct SyllabusDocument: Sendable, Hashable {
    let fileName: String
    let format: SyllabusFileFormat
    /// Bytes saved as the original document. Scans are stored as a generated PDF.
    let data: Data
    /// JPEG images of each scanned page, used for text recognition. Empty for files.
    let scannedPages: [Data]
    let pageCount: Int?

    var byteCount: Int { data.count }
}

/// Loads and validates syllabus documents away from the main actor.
nonisolated enum SyllabusDocumentLoader {
    /// Reads a file chosen with `.fileImporter`, enforcing format and size rules.
    @concurrent
    static func loadFile(at url: URL) async throws -> SyllabusDocument {
        let isScoped = url.startAccessingSecurityScopedResource()
        defer { if isScoped { url.stopAccessingSecurityScopedResource() } }

        let values = try? url.resourceValues(forKeys: [.contentTypeKey, .fileSizeKey, .nameKey])
        let fileName = values?.name ?? url.lastPathComponent

        guard let format = SyllabusFileFormat(contentType: values?.contentType, fileExtension: url.pathExtension) else {
            throw SyllabusImportError.unsupportedFormat(fileExtension: url.pathExtension)
        }
        if format == .doc { throw SyllabusImportError.legacyWordDocument }

        if let size = values?.fileSize, size > SyllabusFileFormat.maximumByteCount {
            throw SyllabusImportError.fileTooLarge(byteCount: size)
        }

        let data: Data
        do {
            data = try Data(contentsOf: url)
        } catch {
            throw SyllabusImportError.unreadableFile
        }
        return try makeDocument(fileName: fileName, format: format, data: data)
    }

    /// Validates in-memory file data. Exposed separately so it can be unit tested.
    static func makeDocument(fileName: String, format: SyllabusFileFormat, data: Data) throws -> SyllabusDocument {
        guard !data.isEmpty else { throw SyllabusImportError.emptyFile }
        guard data.count <= SyllabusFileFormat.maximumByteCount else {
            throw SyllabusImportError.fileTooLarge(byteCount: data.count)
        }

        switch format {
        case .pdf:
            guard let pdf = PDFDocument(data: data) else { throw SyllabusImportError.invalidPDF }
            if pdf.isLocked && !pdf.unlock(withPassword: "") {
                throw SyllabusImportError.passwordProtectedPDF
            }
            return SyllabusDocument(fileName: fileName, format: .pdf, data: data, scannedPages: [], pageCount: pdf.pageCount)
        case .docx:
            guard data.starts(with: [0x50, 0x4B, 0x03, 0x04]) else { throw SyllabusImportError.invalidDOCX }
            return SyllabusDocument(fileName: fileName, format: .docx, data: data, scannedPages: [], pageCount: nil)
        case .doc:
            throw SyllabusImportError.legacyWordDocument
        case .scan:
            throw SyllabusImportError.unsupportedFormat(fileExtension: fileName)
        }
    }

    /// Combines scanned page images into a single PDF that is kept as the original document.
    @concurrent
    static func makeScannedDocument(pages: [Data], date: Date = .now) async throws -> SyllabusDocument {
        guard !pages.isEmpty else { throw SyllabusImportError.scanFailed }

        let pdf = PDFDocument()
        for (index, pageData) in pages.enumerated() {
            try Task.checkCancellation()
            guard let image = UIImage(data: pageData),
                  let page = PDFPage(image: image, options: [.compressionQuality: 0.6]) else {
                throw SyllabusImportError.scanFailed
            }
            pdf.insert(page, at: index)
        }
        guard let data = pdf.dataRepresentation() else { throw SyllabusImportError.scanFailed }
        guard data.count <= SyllabusFileFormat.maximumByteCount else {
            throw SyllabusImportError.scanTooLarge(byteCount: data.count)
        }

        let stamp = date.formatted(.iso8601.year().month().day())
        return SyllabusDocument(
            fileName: "Scanned Syllabus \(stamp).pdf",
            format: .scan,
            data: data,
            scannedPages: pages,
            pageCount: pages.count
        )
    }
}
