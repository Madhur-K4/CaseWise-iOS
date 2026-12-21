import SwiftUI

/// Where the upload flow was opened from.
enum SyllabusOnboardingMode: Hashable {
    /// First launch: saving completes onboarding and the app moves to Home.
    case firstRun
    /// From Settings: saving replaces the current syllabus and returns.
    case replacement
}

/// A syllabus extracted from a document, waiting for the student to confirm it.
struct SyllabusReviewItem: Hashable, Identifiable {
    let syllabus: Syllabus
    let document: SyllabusDocument
    var id: UUID { syllabus.id }
}

/// Step one of onboarding: choose or scan the university syllabus.
struct SyllabusOnboardingView: View {
    var mode: SyllabusOnboardingMode = .firstRun
    var onFinished: () -> Void = {}

    @Environment(\.dismiss) private var dismiss
    @State private var document: SyllabusDocument?
    @State private var isImporterPresented = false
    @State private var isScannerPresented = false
    @State private var isLoadingDocument = false
    @State private var isExtracting = false
    @State private var errorMessage: String?
    @State private var review: SyllabusReviewItem?

    private var isBusy: Bool { isLoadingDocument || isExtracting }
    private var canContinue: Bool { document != nil && !isBusy }

    var body: some View {
        ZStack {
            SyllabusTheme.background.ignoresSafeArea()

            VStack(spacing: 0) {
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 20) {
                        introduction
                        filePicker
                        divider
                        scanButton
                        if let document { SelectedDocumentCard(document: document, onRemove: removeDocument) }
                        if let errorMessage { ErrorBanner(message: errorMessage) }
                        privacyNote
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 24)
                }
                .scrollBounceBehavior(.basedOnSize)

                continueButton
            }
        }
        .navigationTitle(mode == .firstRun ? "Your Syllabus" : "Replace Syllabus")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            // The replacement flow is a sheet, so its first page needs its own way out.
            if mode == .replacement {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
            }
        }
        .fileImporter(
            isPresented: $isImporterPresented,
            allowedContentTypes: SyllabusFileFormat.importableContentTypes,
            allowsMultipleSelection: false,
            onCompletion: handleImport
        )
        .fullScreenCover(isPresented: $isScannerPresented) {
            DocumentScannerView(onCompletion: handleScan)
                .ignoresSafeArea()
        }
        .navigationDestination(item: $review) { item in
            SyllabusReviewView(item: item, mode: mode, onFinished: onFinished)
        }
    }

    // MARK: Sections

    private var introduction: some View {
        VStack(alignment: .leading, spacing: 12) {
            Image(systemName: "books.vertical.fill")
                .font(.title)
                .foregroundStyle(.white)
                .scaledFrame(width: 52, height: 52)
                .background(CaseWisePalette.primaryFill, in: .rect(cornerRadius: 20))
                .accessibilityHidden(true)

            Text("Upload your syllabus")
                .font(.title.weight(.bold))
                .foregroundStyle(SyllabusTheme.ink)
                .padding(.top, 8)

            Text("CaseWise organises your semesters, subjects, units and topics exactly as your university lists them.")
                .font(.subheadline)
                .foregroundStyle(SyllabusTheme.secondaryText)
                
        }
        .padding(.top, 4)
    }

    private var filePicker: some View {
        Button {
            errorMessage = nil
            isImporterPresented = true
        } label: {
            VStack(spacing: 12) {
                Image(systemName: "arrow.up.doc.fill")
                    .font(.title)
                    .foregroundStyle(SyllabusTheme.accent)
                Text("Choose a file")
                    .font(.callout.weight(.bold))
                    .foregroundStyle(SyllabusTheme.ink)
                Text("PDF, DOC or DOCX · Max \(Int64(SyllabusFileFormat.maximumByteCount).formatted(.byteCount(style: .file)))")
                    .font(.footnote)
                    .foregroundStyle(SyllabusTheme.secondaryText)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 32)
            .background(SyllabusTheme.card, in: .rect(cornerRadius: 20))
            .overlay {
                RoundedRectangle(cornerRadius: 20)
                    .strokeBorder(SyllabusTheme.accent.opacity(0.45), style: StrokeStyle(lineWidth: 1.5, dash: [7, 5]))
            }
        }
        .buttonStyle(.plain)
        .disabled(isBusy)
        .accessibilityHint("Opens Files to choose a PDF, DOC or DOCX syllabus")
    }

    private var divider: some View {
        HStack(spacing: 12) {
            Rectangle().fill(Color.primary.opacity(0.1)).frame(height: 1)
            Text("or").font(.footnote.weight(.medium)).foregroundStyle(SyllabusTheme.secondaryText)
            Rectangle().fill(Color.primary.opacity(0.1)).frame(height: 1)
        }
        .accessibilityHidden(true)
    }

    private var scanButton: some View {
        Button {
            errorMessage = nil
            isScannerPresented = true
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "doc.viewfinder")
                    .font(.title3)
                    .foregroundStyle(SyllabusTheme.ink)
                    .scaledFrame(width: 44, height: 44)
                    .background(SyllabusTheme.iconTile, in: .rect(cornerRadius: 10))
                VStack(alignment: .leading, spacing: 4) {
                    Text("Scan syllabus pages")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(SyllabusTheme.ink)
                    Text(DocumentScannerView.isSupported
                         ? "Capture several pages with your camera"
                         : "Scanning needs a device with a camera")
                        .font(.caption)
                        .foregroundStyle(SyllabusTheme.secondaryText)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(Color.secondary)
            }
            .padding(12)
            .background(SyllabusTheme.card, in: .rect(cornerRadius: 20))
        }
        .buttonStyle(.plain)
        .disabled(isBusy || !DocumentScannerView.isSupported)
        .opacity(DocumentScannerView.isSupported ? 1 : 0.55)
    }

    private var privacyNote: some View {
        Label("Read on this device. Your syllabus is never uploaded.", systemImage: "lock.fill")
            .font(.caption)
            .foregroundStyle(SyllabusTheme.secondaryText)
            .frame(maxWidth: .infinity)
    }

    private var continueButton: some View {
        VStack(spacing: 12) {
            if isBusy {
                HStack(spacing: 8) {
                    ProgressView()
                    Text(isExtracting ? "Reading your syllabus…" : "Opening document…")
                        .font(.footnote)
                        .foregroundStyle(SyllabusTheme.secondaryText)
                }
            }
            Button("Continue", action: extract)
                .buttonStyle(SyllabusPrimaryButtonStyle())
                .disabled(!canContinue)
                .accessibilityHint(document == nil ? "Choose or scan your syllabus first" : "")
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .padding(.bottom, 12)
    }

    // MARK: Actions

    private func handleImport(_ result: Result<[URL], any Error>) {
        switch result {
        case .failure(let error):
            errorMessage = error.localizedDescription
        case .success(let urls):
            guard let url = urls.first else { return }
            load { try await SyllabusDocumentLoader.loadFile(at: url) }
        }
    }

    private func handleScan(_ outcome: DocumentScannerView.Outcome) {
        isScannerPresented = false
        switch outcome {
        case .cancelled:
            break
        case .failed(let error):
            errorMessage = error.localizedDescription
        case .scanned(let pages):
            load { try await SyllabusDocumentLoader.makeScannedDocument(pages: pages) }
        }
    }

    private func load(_ operation: @escaping () async throws -> SyllabusDocument) {
        isLoadingDocument = true
        errorMessage = nil
        Task {
            defer { isLoadingDocument = false }
            do {
                document = try await operation()
            } catch {
                document = nil
                errorMessage = error.localizedDescription
            }
        }
    }

    private func removeDocument() {
        document = nil
        errorMessage = nil
    }

    private func extract() {
        guard let document, !isBusy else { return }
        isExtracting = true
        errorMessage = nil
        Task {
            defer { isExtracting = false }
            do {
                let syllabus = try await SyllabusImporter.importSyllabus(from: document)
                review = SyllabusReviewItem(syllabus: syllabus, document: document)
            } catch is CancellationError {
                return
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }
}

// MARK: - Components

private struct SelectedDocumentCard: View {
    let document: SyllabusDocument
    let onRemove: () -> Void

    private var details: String {
        var parts = [document.format.displayName]
        if let pages = document.pageCount {
            parts.append(pages == 1 ? "1 page" : "\(pages) pages")
        }
        parts.append(Int64(document.byteCount).formatted(.byteCount(style: .file)))
        return parts.joined(separator: " · ")
    }

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: document.format.systemImage)
                .font(.title3)
                .foregroundStyle(.red.opacity(0.8))
                .scaledFrame(width: 38, height: 44)
                .background(Color.red.opacity(0.1), in: .rect(cornerRadius: 8))

            VStack(alignment: .leading, spacing: 4) {
                Text(document.fileName)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(SyllabusTheme.ink)
                    .lineLimit(2)
                Text(details)
                    .font(.caption)
                    .foregroundStyle(SyllabusTheme.secondaryText)
            }
            Spacer()
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(SyllabusTheme.success)
                .accessibilityHidden(true)
            Button(action: onRemove) {
                Image(systemName: "xmark")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(CaseWisePalette.ink.opacity(0.6))
                    .scaledFrame(width: 44, height: 44)
                    .contentShape(.rect)
            }
            .accessibilityLabel("Remove \(document.fileName)")
        }
        .padding(16)
        .background(SyllabusTheme.card, in: .rect(cornerRadius: 20))
        .accessibilityElement(children: .contain)
    }
}

struct ErrorBanner: View {
    let message: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(.red)
            Text(message)
                .font(.footnote)
                .foregroundStyle(SyllabusTheme.ink)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(16)
        .background(Color.red.opacity(0.08), in: .rect(cornerRadius: 20))
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    NavigationStack { SyllabusOnboardingView() }
        .environment(SyllabusStore())
}
