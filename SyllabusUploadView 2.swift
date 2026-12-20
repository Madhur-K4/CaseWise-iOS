import SwiftUI
import UniformTypeIdentifiers

struct SyllabusUploadView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var showCamera = false
    @State private var showFileImporter = false
    @State private var showPreview = false
    @State private var showAnalysis = false
    @State private var documentName = ""
    @State private var documentText = ""
    @State private var isReading = false
    @State private var errorMessage: String?

    var body: some View {
        ZStack {
            CaseWisePalette.background.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
              VStack(spacing: 0) {

                Spacer()
                VStack(spacing: 12) {
                    Image(systemName: "arrow.up.doc").font(.system(size: 54, weight: .light)).foregroundStyle(.secondary)
                    Text("Keep your document on this device").font(.headline.weight(.bold))
                    Text("CaseWise extracts local text and checks for exact case-title or citation matches in the bundled case library. It does not send or generate legal analysis.")
                        .font(.footnote).foregroundStyle(.secondary).multilineTextAlignment(.center).lineSpacing(3)
                }.padding(24)
                Spacer()

                if isReading { ProgressView("Reading document…").padding(.bottom, 12) }
                if let errorMessage {
                    Text(errorMessage).font(.caption).foregroundStyle(.red).multilineTextAlignment(.center).padding(.horizontal, 24).padding(.bottom, 10)
                }

                VStack(spacing: 12) {
                    Button { showCamera = true } label: {
                        Label("Choose Document Photo", systemImage: "photo")
                            .font(.subheadline.weight(.semibold)).foregroundStyle(.white)
                            .frame(maxWidth: .infinity).frame(height: 52).background(CaseWisePalette.primaryFill, in: Capsule())
                    }
                    Button { showFileImporter = true } label: {
                        Label("Choose PDF or Text File", systemImage: "folder")
                            .font(.subheadline.weight(.semibold)).foregroundStyle(CaseWisePalette.accent)
                            .frame(maxWidth: .infinity).frame(height: 52).background(CaseWisePalette.chip, in: Capsule())
                    }
                }.padding(.horizontal, 24).padding(.bottom, 20)
              }
              .frame(maxWidth: .infinity)
              .padding(.vertical, 12)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .navigationTitle("Analyze a Document")
        .navigationBarTitleDisplayMode(.inline)
        .fileImporter(isPresented: $showFileImporter,
                      allowedContentTypes: [.pdf, .plainText, .image],
                      allowsMultipleSelection: false,
                      onCompletion: handleFileSelection)
        .navigationDestination(isPresented: $showCamera) {
            CameraCaptureView { name, text in
                documentName = name
                documentText = text
                showPreview = true
            }
        }
        .navigationDestination(isPresented: $showPreview) {
            DocumentPreviewView(documentName: documentName, documentText: documentText) {
                showAnalysis = true
            }
        }
        .navigationDestination(isPresented: $showAnalysis) {
            DocumentAnalysisDetailView(documentName: documentName, extractedText: documentText)
        }
    }

    private func handleFileSelection(_ result: Result<[URL], Error>) {
        switch result {
        case .failure(let error):
            errorMessage = error.localizedDescription
        case .success(let urls):
            guard let url = urls.first else { return }
            isReading = true
            errorMessage = nil
            Task {
                do {
                    let content = try LocalDocumentReader.read(url: url)
                    await MainActor.run {
                        documentName = url.lastPathComponent
                        documentText = content
                        isReading = false
                        showPreview = true
                    }
                } catch {
                    await MainActor.run {
                        errorMessage = error.localizedDescription
                        isReading = false
                    }
                }
            }
        }
    }
}

struct DocumentPreviewView: View {
    @Environment(\.dismiss) private var dismiss
    let documentName: String
    let documentText: String
    let onAnalyze: () -> Void

    var body: some View {
        ZStack {
            CaseWisePalette.background.ignoresSafeArea()
            VStack(spacing: 0) {

                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        Text(documentName).font(.title3.weight(.bold))
                        Text(documentText.isEmpty ? "No selectable text was found in this document." : documentText)
                            .font(.subheadline).lineSpacing(3).textSelection(.enabled)
                    }.frame(maxWidth: .infinity, alignment: .leading)
                        .padding(18).background(CaseWisePalette.card, in: RoundedRectangle(cornerRadius: 18))
                        .padding(.horizontal, 20)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                Button(action: onAnalyze) {
                    Text("Check Bundled Case References")
                        .font(.subheadline.weight(.semibold)).foregroundStyle(.white)
                        .frame(maxWidth: .infinity).frame(height: 52).background(CaseWisePalette.primaryFill, in: Capsule())
                }.disabled(documentText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    .opacity(documentText.isEmpty ? 0.45 : 1)
                    .padding(.horizontal, 20).padding(.vertical, 12)
            }
        }
        .navigationTitle("Document Preview")
        .navigationBarTitleDisplayMode(.inline)
    }
}

enum LocalDocumentReader {
    static func read(url: URL) throws -> String {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        if url.pathExtension.lowercased() == "pdf" {
            guard let pdf = PDFDocument(url: url), let text = pdf.string else {
                throw ReaderError.noText
            }
            return text
        }
        if let text = try? String(contentsOf: url, encoding: .utf8) { return text }
        if let data = try? Data(contentsOf: url), isImage(url) {
            return try ImageTextReader.recognize(data: data)
        }
        throw ReaderError.unsupported
    }

    private static func isImage(_ url: URL) -> Bool {
        ["png", "jpg", "jpeg", "heic", "tif", "tiff"].contains(url.pathExtension.lowercased())
    }

    enum ReaderError: LocalizedError {
        case noText, unsupported
        var errorDescription: String? {
            switch self {
            case .noText: return "No selectable text was found in this PDF. Try choosing a document photo."
            case .unsupported: return "This file could not be read. Choose a text file, PDF, or supported image."
            }
        }
    }
}

import PDFKit
import Vision
import ImageIO

enum ImageTextReader {
    static func recognize(data: Data) throws -> String {
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = true
        try VNImageRequestHandler(data: data).perform([request])
        return (request.results ?? []).compactMap { $0.topCandidates(1).first?.string }.joined(separator: "\n")
    }
}

#Preview {
    NavigationStack { SyllabusUploadView() }
}
