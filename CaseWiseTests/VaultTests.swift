import Foundation
import Testing
@testable import com_srmist_casewise

@MainActor
@Suite("Vault")
struct VaultTests {
    private let directory = URL.temporaryDirectory.appending(path: "vault-tests-\(UUID().uuidString)", directoryHint: .isDirectory)

    private func writeTemp(_ name: String, _ data: Data) throws -> URL {
        let url = URL.temporaryDirectory.appending(path: "\(UUID().uuidString)-\(name)")
        try data.write(to: url)
        return url
    }

    @Test("Uploaded files are saved with their text and survive a reload")
    func importAndReload() async throws {
        let store = VaultStore(directory: directory)
        let url = try writeTemp("notes.txt", Data("Notes on Arnesh Kumar vs State Of Bihar & Anr".utf8))
        try await store.importFile(at: url)

        let item = try #require(store.items.first)
        #expect(item.title.hasSuffix("notes"))
        #expect(item.kind == .text)
        #expect(item.extractedText.contains("Arnesh Kumar"))
        #expect(FileManager.default.fileExists(atPath: store.fileURL(for: item).path()))

        let reloaded = VaultStore(directory: directory)
        #expect(reloaded.items.map(\.id) == [item.id])
    }

    @Test("PDFs and DOCX files are read on device")
    func pdfAndDocx() async throws {
        let store = VaultStore(directory: directory)
        try await store.importFile(at: try writeTemp("syllabus.pdf", Fixtures.data(named: "sample-syllabus", extension: "pdf")))
        try await store.importFile(at: try writeTemp("syllabus.docx", Fixtures.data(named: "sample-syllabus", extension: "docx")))
        #expect(store.items.map(\.kind) == [.word, .pdf])
        #expect(store.items.allSatisfy { $0.extractedText.contains("LLM101") })
    }

    @Test("Unsupported files are rejected with a clear error")
    func unsupported() async throws {
        let store = VaultStore(directory: directory)
        let url = try writeTemp("archive.zip", Data([0x50, 0x4B, 0x03, 0x04]))
        await #expect(throws: VaultImporter.ImportError.self) { try await store.importFile(at: url) }
        #expect(store.items.isEmpty)
    }

    @Test("Rename and delete update the index and remove the file")
    func renameAndDelete() async throws {
        let store = VaultStore(directory: directory)
        try await store.importFile(at: try writeTemp("a.txt", Data("Text".utf8)))
        let item = try #require(store.items.first)
        try store.rename(item, to: "  Moot court notes ")
        #expect(store.items.first?.title == "Moot court notes")

        let fileURL = store.fileURL(for: item)
        try store.delete(item)
        #expect(store.items.isEmpty)
        #expect(!FileManager.default.fileExists(atPath: fileURL.path()))
        #expect(VaultStore(directory: directory).items.isEmpty)
    }

    @Test("Documents are matched to library cases by title or citation, however 'v.' is printed")
    func caseMatching() throws {
        let cases = try CaseRepository.loadCases()
        let printed = "Trimbak vs The State Of Madhya Pradesh on 12 March, 1953\nEquivalent citations: AIR1954SC39"
        #expect(VaultCaseMatcher.matches(in: printed, cases: cases).map(\.id) == ["case003"])
        #expect(VaultCaseMatcher.matches(in: "See 2014 (8) SCC 273 on arrest.", cases: cases).map(\.id) == ["case011"])
        #expect(VaultCaseMatcher.matches(in: "Lecture notes on theft and forgery", cases: cases).isEmpty)
    }
}
