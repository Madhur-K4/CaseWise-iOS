import Foundation
import Observation
import PDFKit
import UIKit
import UniformTypeIdentifiers

/// A document the student scanned or uploaded into their Vault.
nonisolated struct VaultItem: Codable, Identifiable, Hashable, Sendable {
    nonisolated enum Kind: String, Codable, Sendable {
        case scan, pdf, word, image, text

        var label: String {
            switch self {
            case .scan: "Scan"
            case .pdf: "PDF"
            case .word: "Word"
            case .image: "Photo"
            case .text: "Text"
            }
        }

        var symbol: String {
            switch self {
            case .scan: "doc.viewfinder"
            case .pdf: "doc.richtext"
            case .word: "doc.text"
            case .image: "photo"
            case .text: "text.alignleft"
            }
        }

        /// Shown as a PDF preview in the Vault.
        var isPDF: Bool { self == .scan || self == .pdf }
    }

    let id: UUID
    var title: String
    let kind: Kind
    let createdAt: Date
    /// File name inside the Vault's Files folder.
    let storedFileName: String
    let byteCount: Int
    let pageCount: Int?
    /// Text read from the document on device (PDF text, DOCX text or Vision OCR).
    let extractedText: String
}

/// The student's on-device document vault. Files never leave the device.
@MainActor
@Observable
final class VaultStore {
    private(set) var items: [VaultItem] = []
    private(set) var loadError: String?
    private(set) var isImporting = false

    @ObservationIgnored let directory: URL
    @ObservationIgnored private var filesDirectory: URL { directory.appending(path: "Files", directoryHint: .isDirectory) }
    @ObservationIgnored private var indexURL: URL { directory.appending(path: "vault.json") }

    static var defaultDirectory: URL {
        URL.applicationSupportDirectory.appending(path: "Vault", directoryHint: .isDirectory)
    }

    init(directory: URL? = nil) {
        self.directory = directory ?? Self.defaultDirectory
        do {
            if FileManager.default.fileExists(atPath: indexURL.path()) {
                let data = try Data(contentsOf: indexURL)
                items = try Self.decoder.decode([VaultItem].self, from: data)
                    .sorted { $0.createdAt > $1.createdAt }
            }
        } catch {
            loadError = "Your Vault index couldn't be read."
        }
    }

    func fileURL(for item: VaultItem) -> URL {
        filesDirectory.appending(path: item.storedFileName)
    }

    var totalByteCount: Int { items.reduce(0) { $0 + $1.byteCount } }

    // MARK: Adding documents

    func importFile(at url: URL) async throws {
        try await add { try await VaultImporter.prepareFile(at: url) }
    }

    func importScan(pages: [Data]) async throws {
        try await add { try await VaultImporter.prepareScan(pages: pages) }
    }

    func importPhoto(data: Data) async throws {
        try await add { try await VaultImporter.preparePhoto(data: data) }
    }

    private func add(_ prepare: () async throws -> VaultImporter.Prepared) async throws {
        isImporting = true
        defer { isImporting = false }
        let prepared = try await prepare()
        let id = UUID()
        let fileName = "\(id.uuidString).\(prepared.fileExtension)"
        try FileManager.default.createDirectory(at: filesDirectory, withIntermediateDirectories: true)
        try prepared.data.write(to: filesDirectory.appending(path: fileName), options: [.atomic, .completeFileProtection])
        let item = VaultItem(
            id: id, title: prepared.title, kind: prepared.kind, createdAt: .now,
            storedFileName: fileName, byteCount: prepared.data.count,
            pageCount: prepared.pageCount, extractedText: prepared.text
        )
        items.insert(item, at: 0)
        try persist()
    }

    // MARK: Editing

    func rename(_ item: VaultItem, to title: String) throws {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let index = items.firstIndex(where: { $0.id == item.id }) else { return }
        items[index].title = trimmed
        try persist()
    }

    func delete(_ item: VaultItem) throws {
        items.removeAll { $0.id == item.id }
        try? FileManager.default.removeItem(at: fileURL(for: item))
        try persist()
    }

    private func persist() throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try Self.encoder.encode(items).write(to: indexURL, options: [.atomic, .completeFileProtection])
    }

    private static var encoder: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return encoder
    }

    private static var decoder: JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }
}

/// Reads documents and extracts their text off the main actor, reusing the syllabus readers
/// (PDFKit, the DOCX reader and Vision OCR).
nonisolated enum VaultImporter {
    static let maximumByteCount = 25_000_000

    struct Prepared: Sendable {
        let title: String
        let kind: VaultItem.Kind
        let data: Data
        let fileExtension: String
        let pageCount: Int?
        let text: String
    }

    enum ImportError: LocalizedError {
        case unsupported(String)
        case tooLarge
        case unreadable
        case emptyScan

        var errorDescription: String? {
            switch self {
            case .unsupported(let ext):
                "“.\(ext)” files can't be added. Choose a PDF, Word (.docx), image or text file."
            case .tooLarge: "This file is larger than 25 MB."
            case .unreadable: "This file couldn't be read."
            case .emptyScan: "The scan didn't contain any pages."
            }
        }
    }

    @concurrent
    static func prepareFile(at url: URL) async throws -> Prepared {
        let isScoped = url.startAccessingSecurityScopedResource()
        defer { if isScoped { url.stopAccessingSecurityScopedResource() } }

        let values = try? url.resourceValues(forKeys: [.contentTypeKey, .fileSizeKey])
        if let size = values?.fileSize, size > maximumByteCount { throw ImportError.tooLarge }
        guard let data = try? Data(contentsOf: url) else { throw ImportError.unreadable }
        guard data.count <= maximumByteCount else { throw ImportError.tooLarge }

        let ext = url.pathExtension.lowercased()
        let type = values?.contentType ?? UTType(filenameExtension: ext)
        let title = url.deletingPathExtension().lastPathComponent

        if type?.conforms(to: .pdf) == true || ext == "pdf" {
            guard let pdf = PDFDocument(data: data) else { throw ImportError.unreadable }
            let text = await extractText(SyllabusDocument(fileName: title, format: .pdf, data: data, scannedPages: [], pageCount: pdf.pageCount))
            return Prepared(title: title, kind: .pdf, data: data, fileExtension: "pdf", pageCount: pdf.pageCount, text: text)
        }
        if ext == "docx" || type == SyllabusFileFormat.docxType {
            let text = (try? DOCXTextExtractor.extract(from: data))?.joinedText ?? ""
            return Prepared(title: title, kind: .word, data: data, fileExtension: "docx", pageCount: nil, text: text)
        }
        if type?.conforms(to: .image) == true {
            return try await preparePhoto(data: data, title: title)
        }
        if type?.conforms(to: .text) == true || ["txt", "md", "rtf"].contains(ext) {
            let text = String(data: data, encoding: .utf8) ?? String(decoding: data, as: UTF8.self)
            return Prepared(title: title, kind: .text, data: data, fileExtension: ext.isEmpty ? "txt" : ext, pageCount: nil, text: text)
        }
        throw ImportError.unsupported(ext.isEmpty ? "unknown" : ext)
    }

    /// Combines scanned pages into one PDF and reads them with OCR.
    @concurrent
    static func prepareScan(pages: [Data], date: Date = .now) async throws -> Prepared {
        guard !pages.isEmpty else { throw ImportError.emptyScan }
        let pdf = PDFDocument()
        for (index, pageData) in pages.enumerated() {
            guard let image = UIImage(data: pageData),
                  let page = PDFPage(image: image, options: [.compressionQuality: 0.6]) else { throw ImportError.unreadable }
            pdf.insert(page, at: index)
        }
        guard let data = pdf.dataRepresentation() else { throw ImportError.unreadable }
        guard data.count <= maximumByteCount else { throw ImportError.tooLarge }
        let title = "Scan \(date.formatted(date: .abbreviated, time: .shortened))"
        let text = await extractText(SyllabusDocument(fileName: title, format: .scan, data: data, scannedPages: pages, pageCount: pages.count))
        return Prepared(title: title, kind: .scan, data: data, fileExtension: "pdf", pageCount: pages.count, text: text)
    }

    @concurrent
    static func preparePhoto(data: Data, title: String? = nil, date: Date = .now) async throws -> Prepared {
        guard data.count <= maximumByteCount else { throw ImportError.tooLarge }
        guard let image = UIImage(data: data), let jpeg = image.jpegData(compressionQuality: 0.85) else {
            throw ImportError.unreadable
        }
        let name = title ?? "Photo \(date.formatted(date: .abbreviated, time: .shortened))"
        let text = await extractText(SyllabusDocument(fileName: name, format: .scan, data: jpeg, scannedPages: [jpeg], pageCount: 1))
        return Prepared(title: name, kind: .image, data: jpeg, fileExtension: "jpg", pageCount: 1, text: text)
    }

    /// Text from the document, or an empty string when none can be read.
    private static func extractText(_ document: SyllabusDocument) async -> String {
        (try? await DocumentTextExtractor().extract(from: document))?.joinedText ?? ""
    }
}

extension ExtractedText {
    nonisolated var joinedText: String {
        lines.map(\.text).joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

/// Finds library cases named or cited in a document's text.
nonisolated enum VaultCaseMatcher {
    static func matches(in text: String, cases: [LegalCase]) -> [LegalCase] {
        guard !text.isEmpty else { return [] }
        let words = normalizedWords(text)
        let compact = compacted(text)
        return cases.filter { item in
            let title = normalizedWords(item.title)
            if title.count > 8 && words.contains(title) { return true }
            if item.allCitations.contains(where: { citation in
                let key = compacted(citation)
                return key.count >= 6 && compact.contains(key)
            }) { return true }
            return false
        }
    }

    /// Lowercased words with "vs", "vs." and "v." treated alike and punctuation removed.
    static func normalizedWords(_ text: String) -> String {
        let words = text.lowercased()
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { !$0.isEmpty }
            .map { $0 == "vs" || $0 == "versus" ? "v" : $0 }
        return " " + words.joined(separator: " ") + " "
    }

    /// Letters and digits only, for citations printed with or without spaces.
    static func compacted(_ text: String) -> String {
        String(text.lowercased().unicodeScalars.filter(CharacterSet.alphanumerics.contains))
    }
}
