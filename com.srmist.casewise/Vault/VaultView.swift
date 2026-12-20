import PDFKit
import PhotosUI
import SwiftUI
import UniformTypeIdentifiers

/// Every document the student scans or uploads, saved on device.
struct VaultView: View {
    @Environment(VaultStore.self) private var vault
    @State private var searchText = ""
    @State private var showScanner = false
    @State private var showImporter = false
    @State private var showPhotoPicker = false
    @State private var photoItem: PhotosPickerItem?
    @State private var errorMessage: String?
    @State private var renameTarget: VaultItem?
    @State private var renameText = ""
    @State private var deleteTarget: VaultItem?
    @State private var openedItem: VaultItem?

    private static let importTypes: [UTType] = [.pdf, SyllabusFileFormat.docxType, .image, .plainText]

    private var visibleItems: [VaultItem] {
        let query = searchText.trimmingCharacters(in: .whitespaces)
        guard !query.isEmpty else { return vault.items }
        return vault.items.filter {
            $0.title.localizedCaseInsensitiveContains(query) || $0.extractedText.localizedCaseInsensitiveContains(query)
        }
    }

    var body: some View {
        Group {
            if vault.items.isEmpty {
                emptyState
            } else {
                List {
                    Section {
                        summaryRow
                            .listRowInsets(EdgeInsets())
                            .listRowBackground(Color.clear)
                    }
                    if let loadError = vault.loadError {
                        Section { Text(loadError).font(.footnote).foregroundStyle(.secondary) }
                    }
                    Section(searchText.isEmpty ? "Documents" : "Results") {
                        if visibleItems.isEmpty {
                            Text("No documents match “\(searchText)”.").font(.subheadline).foregroundStyle(.secondary)
                        }
                        ForEach(visibleItems) { item in
                            Button { openedItem = item } label: { VaultRow(item: item) }
                                .buttonStyle(.plain)
                                .swipeActions {
                                    Button("Delete", systemImage: "trash", role: .destructive) { deleteTarget = item }
                                    Button("Rename", systemImage: "pencil") { beginRename(item) }.tint(.gray)
                                }
                                .contextMenu { itemMenu(item) }
                        }
                    }
                }
                .listStyle(.insetGrouped)
                .scrollContentBackground(.hidden)
                .searchable(text: $searchText, prompt: "Search titles and text")
            }
        }
        .background(CaseWisePalette.background)
        .navigationTitle("Vault")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) { addMenu }
        }
        .overlay {
            if vault.isImporting {
                VStack(spacing: 10) {
                    ProgressView()
                    Text("Saving to Vault…").font(.subheadline.weight(.medium))
                    Text("Reading the text on this device").font(.caption).foregroundStyle(.secondary)
                }
                .padding(22)
                .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 18))
            }
        }
        .navigationDestination(item: $openedItem) { VaultItemDetailView(itemID: $0.id) }
        .fullScreenCover(isPresented: $showScanner) {
            DocumentScannerView { outcome in
                showScanner = false
                if case .scanned(let pages) = outcome { run { try await vault.importScan(pages: pages) } }
                if case .failed(let error) = outcome { errorMessage = error.localizedDescription }
            }
            .ignoresSafeArea()
        }
        .fileImporter(isPresented: $showImporter, allowedContentTypes: Self.importTypes, allowsMultipleSelection: true) { result in
            switch result {
            case .success(let urls):
                run { for url in urls { try await vault.importFile(at: url) } }
            case .failure(let error):
                errorMessage = error.localizedDescription
            }
        }
        .photosPicker(isPresented: $showPhotoPicker, selection: $photoItem, matching: .images)
        .onChange(of: photoItem) { _, item in
            guard let item else { return }
            photoItem = nil
            run {
                guard let data = try await item.loadTransferable(type: Data.self) else { throw VaultImporter.ImportError.unreadable }
                try await vault.importPhoto(data: data)
            }
        }
        .alert("Couldn't Add Document", isPresented: Binding(get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(errorMessage ?? "")
        }
        .alert("Rename Document", isPresented: Binding(get: { renameTarget != nil }, set: { if !$0 { renameTarget = nil } })) {
            TextField("Title", text: $renameText)
            Button("Cancel", role: .cancel) {}
            Button("Save") { if let renameTarget { try? vault.rename(renameTarget, to: renameText) } }
        }
        .confirmationDialog("Delete this document?", isPresented: Binding(get: { deleteTarget != nil }, set: { if !$0 { deleteTarget = nil } }),
                            titleVisibility: .visible) {
            Button("Delete", role: .destructive) { if let deleteTarget { try? vault.delete(deleteTarget) } }
        } message: {
            Text("It will be removed from this device.")
        }
    }

    // MARK: Pieces

    private var addMenu: some View {
        Menu {
            if DocumentScannerView.isSupported {
                Button("Scan Document", systemImage: "doc.viewfinder") { showScanner = true }
            }
            Button("Choose Photo", systemImage: "photo.on.rectangle") { showPhotoPicker = true }
            Button("Choose File", systemImage: "folder") { showImporter = true }
        } label: {
            Label("Upload", systemImage: "arrow.up.doc")
        }
        .accessibilityLabel("Upload to Vault")
    }

    private var summaryRow: some View {
        HStack(spacing: 12) {
            Image(systemName: "lock.shield.fill")
                .font(.title3)
                .foregroundStyle(.white)
                .frame(width: 44, height: 44)
                .background(CaseWisePalette.primaryFill, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                Text("\(vault.items.count) document\(vault.items.count == 1 ? "" : "s")")
                    .font(.headline)
                Text("\(ByteCountFormatter.string(fromByteCount: Int64(vault.totalByteCount), countStyle: .file)) · stored only on this device")
                    .font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(14)
        .background(CaseWisePalette.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var emptyState: some View {
        ScrollView {
            VStack(spacing: 14) {
                Image(systemName: "archivebox")
                    .font(.system(size: 48, weight: .light))
                    .foregroundStyle(.secondary)
                    .padding(.top, 72)
                Text("Your Vault is empty").font(.title2.bold())
                Text("Scan or upload judgments, notes and case studies. Each one is saved here with its text, so you can search it and see which library cases it mentions. Nothing leaves this device.")
                    .font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)
                    .padding(.horizontal, 12)
                Text("PDF, Word (.docx), images and text files up to 25 MB.")
                    .font(.caption).foregroundStyle(.secondary)
                    .padding(.top, 4)
            }
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 24)
        }
        .overlay(alignment: .topTrailing) { AddHint() }
    }

    @ViewBuilder private func itemMenu(_ item: VaultItem) -> some View {
        Button("Rename", systemImage: "pencil") { beginRename(item) }
        ShareLink(item: vault.fileURL(for: item)) { Label("Share", systemImage: "square.and.arrow.up") }
        Button("Delete", systemImage: "trash", role: .destructive) { deleteTarget = item }
    }

    private func beginRename(_ item: VaultItem) {
        renameText = item.title
        renameTarget = item
    }

    private func run(_ work: @escaping () async throws -> Void) {
        Task {
            do { try await work() } catch { errorMessage = error.localizedDescription }
        }
    }
}

private struct VaultRow: View {
    let item: VaultItem

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: item.kind.symbol)
                .font(.body.weight(.medium))
                .foregroundStyle(CaseWisePalette.ink)
                .frame(width: 40, height: 40)
                .background(CaseWisePalette.chip, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            VStack(alignment: .leading, spacing: 3) {
                Text(item.title).font(.subheadline.weight(.semibold)).lineLimit(2)
                Text(item.metadataLine).font(.caption).foregroundStyle(.secondary).lineLimit(1)
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right").font(.caption.weight(.semibold)).foregroundStyle(.tertiary)
        }
        .padding(.vertical, 4)
        .contentShape(.rect)
    }
}

extension VaultItem {
    var metadataLine: String {
        var parts = [kind.label]
        if let pageCount { parts.append("\(pageCount) page\(pageCount == 1 ? "" : "s")") }
        parts.append(ByteCountFormatter.string(fromByteCount: Int64(byteCount), countStyle: .file))
        parts.append(createdAt.formatted(date: .abbreviated, time: .omitted))
        return parts.joined(separator: " · ")
    }
}

// MARK: - Detail

struct VaultItemDetailView: View {
    let itemID: UUID
    @Environment(VaultStore.self) private var vault
    @Environment(\.dismiss) private var dismiss
    @State private var cases: [LegalCase] = []
    @State private var showFullText = false
    @State private var renaming = false
    @State private var renameText = ""
    @State private var confirmDelete = false

    private var item: VaultItem? { vault.items.first { $0.id == itemID } }

    var body: some View {
        Group {
            if let item {
                content(item)
            } else {
                ContentUnavailableView("Document Removed", systemImage: "trash")
            }
        }
        .background(CaseWisePalette.background)
        .navigationTitle(item?.title ?? "Document")
        .navigationBarTitleDisplayMode(.inline)
        .task { cases = (try? CaseRepository.loadCases()) ?? [] }
    }

    private func content(_ item: VaultItem) -> some View {
        let matches = VaultCaseMatcher.matches(in: item.extractedText, cases: cases)
        return ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                preview(item)

                VStack(alignment: .leading, spacing: 4) {
                    Text(item.title).font(.title3.bold())
                    Text(item.metadataLine).font(.footnote).foregroundStyle(.secondary)
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("CASES IN YOUR LIBRARY").font(.caption2.weight(.bold)).tracking(1).foregroundStyle(.secondary)
                    if matches.isEmpty {
                        Text("This document doesn't name or cite any case in the library.")
                            .font(.subheadline).foregroundStyle(.secondary)
                            .padding(14).frame(maxWidth: .infinity, alignment: .leading)
                            .background(CaseWisePalette.card, in: RoundedRectangle(cornerRadius: 14))
                    } else {
                        ForEach(matches) { legalCase in
                            NavigationLink { CaseDetailView(legalCase: legalCase) } label: {
                                HStack {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(legalCase.title).font(.subheadline.weight(.semibold)).multilineTextAlignment(.leading)
                                        Text("\(legalCase.courtBadgeText) · \(String(legalCase.year))").font(.caption).foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    Image(systemName: "chevron.right").font(.caption.weight(.semibold)).foregroundStyle(.tertiary)
                                }
                                .padding(14)
                                .background(CaseWisePalette.card, in: RoundedRectangle(cornerRadius: 14))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("TEXT").font(.caption2.weight(.bold)).tracking(1).foregroundStyle(.secondary)
                        Spacer()
                        if item.extractedText.count > 600 {
                            Button(showFullText ? "Show less" : "Show all") { withAnimation { showFullText.toggle() } }
                                .font(.footnote.weight(.semibold))
                        }
                    }
                    Text(item.extractedText.isEmpty ? "No text could be read from this document." : item.extractedText)
                        .font(.footnote).lineSpacing(3)
                        .foregroundStyle(item.extractedText.isEmpty ? .secondary : .primary)
                        .lineLimit(showFullText ? nil : 12)
                        .textSelection(.enabled)
                        .padding(14).frame(maxWidth: .infinity, alignment: .leading)
                        .background(CaseWisePalette.card, in: RoundedRectangle(cornerRadius: 14))
                }
            }
            .padding(20)
        }
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                ShareLink(item: vault.fileURL(for: item))
                Menu {
                    Button("Rename", systemImage: "pencil") { renameText = item.title; renaming = true }
                    Button("Delete", systemImage: "trash", role: .destructive) { confirmDelete = true }
                } label: {
                    Image(systemName: "ellipsis")
                }
            }
        }
        .alert("Rename Document", isPresented: $renaming) {
            TextField("Title", text: $renameText)
            Button("Cancel", role: .cancel) {}
            Button("Save") { try? vault.rename(item, to: renameText) }
        }
        .confirmationDialog("Delete this document?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Delete", role: .destructive) {
                try? vault.delete(item)
                dismiss()
            }
        }
    }

    @ViewBuilder private func preview(_ item: VaultItem) -> some View {
        let url = vault.fileURL(for: item)
        if item.kind.isPDF {
            PDFPreview(url: url)
                .frame(height: 420)
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.primary.opacity(0.06)))
        } else if item.kind == .image, let image = UIImage(contentsOfFile: url.path()) {
            Image(uiImage: image)
                .resizable()
                .scaledToFit()
                .frame(maxWidth: .infinity, maxHeight: 420)
                .clipShape(RoundedRectangle(cornerRadius: 16))
        }
    }
}

/// Points to the + button in the navigation bar when the Vault is empty.
private struct AddHint: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var nudged = false

    var body: some View {
        HStack(alignment: .top, spacing: 6) {
            Text("Tap here to add your first document")
                .font(.footnote.weight(.medium))
                .foregroundStyle(CaseWisePalette.ink)
                .padding(.horizontal, 12).padding(.vertical, 8)
                .background(CaseWisePalette.chip, in: Capsule())
                .padding(.top, 14)
            Image(systemName: "arrow.turn.right.up")
                .font(.title3.weight(.semibold))
                .foregroundStyle(CaseWisePalette.ink)
                .offset(y: nudged ? -3 : 0)
        }
        .padding(.trailing, 24)
        .padding(.top, 4)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Tap the Upload button at the top to add your first document")
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 1.2).repeatForever(autoreverses: true)) { nudged = true }
        }
    }
}

/// PDFKit has no SwiftUI view, so this wraps `PDFView` for previews.
private struct PDFPreview: UIViewRepresentable {
    let url: URL

    func makeUIView(context: Context) -> PDFView {
        let view = PDFView()
        view.autoScales = true
        view.displayMode = .singlePageContinuous
        view.backgroundColor = UIColor(CaseWisePalette.chip)
        view.document = PDFDocument(url: url)
        return view
    }

    func updateUIView(_ view: PDFView, context: Context) {
        if view.document?.documentURL != url { view.document = PDFDocument(url: url) }
    }
}

#Preview {
    NavigationStack { VaultView() }
        .environment(VaultStore(directory: URL.temporaryDirectory.appending(path: "vault-preview")))
        .environmentObject(ProgressStore())
}
