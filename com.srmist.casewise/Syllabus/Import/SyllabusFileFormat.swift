import Foundation
import UniformTypeIdentifiers

/// The syllabus formats CaseWise accepts.
///
/// iOS only reads plain text, RTF, RTFD and HTML through `NSAttributedString`. The Word
/// reading types (`.docFormat`, `.officeOpenXML`) are macOS-only, so:
/// - DOCX (an Office Open XML ZIP package) is read with Compression + `XMLParser`.
/// - Legacy binary DOC can be selected but is rejected with a clear message, because no
///   native iOS framework can extract its text.
nonisolated enum SyllabusFileFormat: String, Codable, Sendable, Hashable, CaseIterable {
    case pdf
    case docx
    case doc
    /// Pages captured with the VisionKit document camera, stored as a PDF.
    case scan

    static let maximumByteCount = 10_000_000

    static let docxType = UTType("org.openxmlformats.wordprocessingml.document")
        ?? UTType(filenameExtension: "docx", conformingTo: .data)
        ?? .data

    static let docType = UTType("com.microsoft.word.doc")
        ?? UTType(filenameExtension: "doc", conformingTo: .data)
        ?? .data

    /// Content types offered by the file importer.
    static let importableContentTypes: [UTType] = [.pdf, docxType, docType]

    init?(contentType: UTType?, fileExtension: String) {
        if let contentType {
            if contentType.conforms(to: .pdf) { self = .pdf; return }
            if contentType.conforms(to: Self.docxType) { self = .docx; return }
            if contentType.conforms(to: Self.docType) { self = .doc; return }
        }
        switch fileExtension.lowercased() {
        case "pdf": self = .pdf
        case "docx": self = .docx
        case "doc": self = .doc
        default: return nil
        }
    }

    var displayName: String {
        switch self {
        case .pdf: "PDF"
        case .docx: "DOCX"
        case .doc: "DOC"
        case .scan: "Scanned pages"
        }
    }

    /// Extension used when the original document is saved on device.
    var storedFileExtension: String {
        switch self {
        case .pdf, .scan: "pdf"
        case .docx: "docx"
        case .doc: "doc"
        }
    }

    var systemImage: String {
        switch self {
        case .pdf: "doc.richtext.fill"
        case .docx, .doc: "doc.text.fill"
        case .scan: "doc.viewfinder.fill"
        }
    }
}
