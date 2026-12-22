import PhotosUI
import SwiftUI
import UniformTypeIdentifiers

private typealias LatestCasesFilter = CaseLibraryFilter

struct LatestCasesView: View {
    @EnvironmentObject private var progress: ProgressStore
    @Environment(SyllabusStore.self) private var syllabusStore
    @Environment(VaultStore.self) private var vault
    @Environment(GeneratedQuizStore.self) private var quizStore
    @State private var cases: [LegalCase] = []
    @State private var searchText = ""
    @State private var selectedFilter: LatestCasesFilter = .all
    @State private var sortNewestFirst = true
    @State private var errorMessage: String?

    // Upload to Vault
    @State private var showScanner = false
    @State private var showImporter = false
    @State private var showPhotoPicker = false
    @State private var photoItem: PhotosPickerItem?
    @State private var uploadError: String?
    @State private var uploadedCount = 0
    @State private var showUploadDone = false
    @State private var navigateToVault = false

    private static let importTypes: [UTType] = [.pdf, SyllabusFileFormat.docxType, .image, .plainText]

    private var visibleCases: [LegalCase] {
        CaseLibraryQuery(
            filter: selectedFilter,
            highCourtName: nil,
            searchText: searchText,
            newestFirst: sortNewestFirst,
            syllabusCaseIDs: syllabusStore.mappedCaseIDs
        ).apply(to: cases)
    }

    var body: some View {
        withUploadFlow(library)
            .task { loadCases() }
    }

    private var library: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                filterChips

                if errorMessage == nil && isBrowsing && !cases.isEmpty {
                    CaseBrowseView(cases: cases, questionCounts: questionCounts)
                } else {
                    latestHeading
                    caseList
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 4)
            .padding(.bottom, 24)
        }
        .scrollIndicators(.hidden)
        .scrollDismissesKeyboard(.interactively)
        .background(CaseWisePalette.background)
        .navigationTitle("Cases")
        .toolbarTitleDisplayMode(.inlineLarge)
        .searchable(text: $searchText, placement: .navigationBarDrawer(displayMode: .always), prompt: "Cases, parties, lawyers, judges")
        .toolbar {
            // Trailing, so it stays a visible button: with the inline large title on the
            // leading side, a leading item is moved into the "More" overflow menu.
            ToolbarItem(placement: .topBarTrailing) { uploadMenu }
        }
    }

    /// The netflix-style rows are the default; searching or choosing a filter shows the plain list.
    private var isBrowsing: Bool {
        selectedFilter == .all && searchText.trimmingCharacters(in: .whitespaces).isEmpty
    }

    @ViewBuilder private var caseList: some View {
        if let errorMessage {
            ContentUnavailableView("Unable to Load Cases", systemImage: "exclamationmark.triangle", description: Text(errorMessage))
                .padding(.top, 20)
        } else if visibleCases.isEmpty {
            ContentUnavailableView(
                emptyTitle,
                systemImage: "doc.text.magnifyingglass",
                description: Text(emptyDescription)
            )
            .padding(.top, 32)
        } else {
            LazyVStack(spacing: 12) {
                ForEach(visibleCases) { item in
                    caseCard(item)
                }
            }
        }
    }

    /// Progress overlay, pickers and alerts for uploading to the Vault.
    private func withUploadFlow<Content: View>(_ content: Content) -> some View {
        content
        .overlay {
            if vault.isImporting {
                VStack(spacing: 12) {
                    ProgressView()
                    Text("Uploading…").font(.subheadline.weight(.medium))
                    Text("Reading the text on this device").font(.caption).foregroundStyle(.secondary)
                }
                .padding(24)
                .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 20))
            }
        }
        .fullScreenCover(isPresented: $showScanner) {
            DocumentScannerView { outcome in
                showScanner = false
                if case .scanned(let pages) = outcome { upload { try await vault.importScan(pages: pages); return 1 } }
                if case .failed(let error) = outcome { uploadError = error.localizedDescription }
            }
            .ignoresSafeArea()
        }
        .fileImporter(isPresented: $showImporter, allowedContentTypes: Self.importTypes, allowsMultipleSelection: true) { result in
            switch result {
            case .success(let urls):
                upload {
                    for url in urls { try await vault.importFile(at: url) }
                    return urls.count
                }
            case .failure(let error):
                uploadError = error.localizedDescription
            }
        }
        .photosPicker(isPresented: $showPhotoPicker, selection: $photoItem, matching: .images)
        .onChange(of: photoItem) { _, item in
            guard let item else { return }
            photoItem = nil
            upload {
                guard let data = try await item.loadTransferable(type: Data.self) else { throw VaultImporter.ImportError.unreadable }
                try await vault.importPhoto(data: data)
                return 1
            }
        }
        .alert("Couldn't Upload", isPresented: Binding(get: { uploadError != nil }, set: { if !$0 { uploadError = nil } })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(uploadError ?? "")
        }
        .alert(uploadedCount == 1 ? "Saved to Vault" : "\(uploadedCount) Documents Saved", isPresented: $showUploadDone) {
            Button("Open Vault") { navigateToVault = true }
            Button("OK", role: .cancel) {}
        } message: {
            Text("Find your uploads, with their text and the library cases they mention, in Profile › Vault.")
        }
        .navigationDestination(isPresented: $navigateToVault) { VaultView() }
    }

    /// Scan, photo or file upload. Uploads are saved to the Vault on this device.
    private var uploadMenu: some View {
        Menu {
            if DocumentScannerView.isSupported {
                Button("Scan Document", systemImage: "doc.viewfinder") { showScanner = true }
            }
            Button("Choose Photo", systemImage: "photo.on.rectangle") { showPhotoPicker = true }
            Button("Choose File", systemImage: "folder") { showImporter = true }
        } label: {
            // "square.and.arrow.up" is the system Share symbol; uploads use "arrow.up.doc".
            Label("Upload", systemImage: "arrow.up.doc")
        }
        .disabled(vault.isImporting)
        .accessibilityLabel("Upload document")
    }

    private func upload(_ work: @escaping () async throws -> Int) {
        Task {
            do {
                uploadedCount = try await work()
                showUploadDone = uploadedCount > 0
            } catch {
                uploadError = error.localizedDescription
            }
        }
    }

    private var filterChips: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                ForEach(LatestCasesFilter.allCases) { filter in
                    Button { selectedFilter = filter } label: {
                        chipLabel(filter.rawValue, isSelected: selectedFilter == filter)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .scrollIndicators(.hidden)
        .contentMargins(.horizontal, 16, for: .scrollContent)
        .padding(.horizontal, -16)
    }

    private func chipLabel(_ title: String, isSelected: Bool) -> some View {
        Text(title)
        .font(.subheadline.weight(isSelected ? .semibold : .regular))
        .foregroundStyle(isSelected ? Color.white : CaseWisePalette.ink)
        .padding(.horizontal, 16)
        .frame(minHeight: 36)
        .background(isSelected ? CaseWisePalette.primaryFill : CaseWisePalette.chip, in: .capsule)
        .padding(.vertical, 4) // 44 pt touch target around a 36 pt chip
        .contentShape(.rect)
        .animation(.snappy(duration: 0.2), value: isSelected)
    }

    private var latestHeading: some View {
        HStack(alignment: .center) {
            Text(visibleCases.count == 1 ? "1 case" : "\(visibleCases.count) cases")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.secondary)
            Spacer()
            Menu {
                Button {
                    sortNewestFirst = true
                } label: {
                    if sortNewestFirst { Label("Most recent", systemImage: "checkmark") }
                    else { Text("Most recent") }
                }
                Button {
                    sortNewestFirst = false
                } label: {
                    if !sortNewestFirst { Label("Oldest first", systemImage: "checkmark") }
                    else { Text("Oldest first") }
                }
            } label: {
                HStack(spacing: 4) {
                    Text(sortNewestFirst ? "Most recent" : "Oldest first")
                    Image(systemName: "chevron.down")
                        .font(.caption.weight(.semibold))
                }
                .font(.subheadline.weight(.medium))
                .foregroundStyle(CaseWisePalette.accent)
                .frame(minHeight: 44)
                .contentShape(.rect)
            }
            .accessibilityLabel("Sort cases, currently \(sortNewestFirst ? "Most recent" : "Oldest first")")
        }
        .padding(.top, 4)
    }

    private func caseCard(_ item: LegalCase) -> some View {
        VStack(spacing: 0) {
            caseLink(item)
            if selectedFilter == .syllabus {
                syllabusFooter(for: item)
            }
        }
        .background(CaseWisePalette.card, in: .rect(cornerRadius: 20, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(CaseWisePalette.border, lineWidth: 1))
    }

    @ViewBuilder private func syllabusFooter(for item: LegalCase) -> some View {
        let mapped = syllabusStore.topicLocations(forCase: item.id)
        if let first = mapped.first {
            Divider().padding(.horizontal, 16)
            Label {
                Text(mapped.count > 1 ? "\(first.topic.title) +\(mapped.count - 1) more" : first.topic.title)
                    .lineLimit(1)
            } icon: {
                Image(systemName: "checkmark.circle.fill")
            }
            .font(.footnote.weight(.medium))
            .foregroundStyle(SyllabusTheme.successText)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
        }
    }

    private func caseLink(_ item: LegalCase) -> some View {
        NavigationLink { CaseDetailView(legalCase: item) } label: {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 8) {
                    Text(item.courtBadgeText)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(CaseWisePalette.badgeText)
                        .lineLimit(1)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 4)
                        .background(CaseWisePalette.badgeFill, in: Capsule())
                    Spacer(minLength: 4)
                    if let status = item.caseStatus {
                        statusBadge(status)
                    }
                }

                HStack(alignment: .center, spacing: 12) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(item.title)
                            .font(.headline)
                            .foregroundStyle(CaseWisePalette.ink)
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                        Text(metadataLine(for: item))
                            .font(.footnote)
                            .foregroundStyle(CaseWisePalette.metaText)
                            .lineLimit(1)
                        Text(item.judgmentDate ?? "Judgment year \(item.year)")
                            .font(.footnote)
                            .foregroundStyle(CaseWisePalette.metaText)
                    }
                    Spacer(minLength: 36)
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(.rect(cornerRadius: 20))
        }
        .buttonStyle(.plain)
        .contextMenu {
            Button {
                progress.toggleBookmark(for: item.id)
            } label: {
                Label(progress.isBookmarked(item.id) ? "Remove Bookmark" : "Bookmark",
                      systemImage: progress.isBookmarked(item.id) ? "bookmark.slash" : "bookmark")
            }
        }
        .overlay(alignment: .bottomTrailing) {
            Button { progress.toggleBookmark(for: item.id) } label: {
                Image(systemName: progress.isBookmarked(item.id) ? "bookmark.fill" : "bookmark")
                    .font(.subheadline)
                    .foregroundStyle(progress.isBookmarked(item.id) ? CaseWisePalette.accent : Color.primary.opacity(0.65))
                    .scaledFrame(width: 44, height: 44)
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .padding(.trailing, 4)
            .accessibilityLabel(progress.isBookmarked(item.id) ? "Remove bookmark" : "Bookmark case")
        }
        .accessibilityLabel("Open case: \(item.title)")
    }

    @ViewBuilder private func statusBadge(_ status: String) -> some View {
        HStack(spacing: 4) {
            Circle().fill(statusColor(status)).frame(width: 5, height: 5)
            Text(status)
        }
        .font(.caption.weight(.semibold))
        .foregroundStyle(statusColor(status))
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(statusColor(status).opacity(0.12), in: Capsule())
    }

    private func statusColor(_ status: String) -> Color {
        status.localizedCaseInsensitiveContains("closed")
            ? Color(red: 0.16, green: 0.55, blue: 0.39)
            : Color(red: 0.68, green: 0.37, blue: 0.08)
    }

    private func metadataLine(for item: LegalCase) -> String {
        let provisions = item.relevantStatutes?.first
            .map { $0.replacingOccurrences(of: "Indian Penal Code, 1860, ", with: "") }
        return [item.displayCategory, provisions].compactMap { $0 }.joined(separator: " · ")
    }

    private var emptyTitle: String {
        selectedFilter == .syllabus ? "No Syllabus Cases" : "No Cases Found"
    }

    private var emptyDescription: String {
        if selectedFilter == .syllabus {
            if syllabusStore.syllabus == nil {
                return "Upload your syllabus from Profile › Syllabus to see cases mapped to your topics."
            }
            return syllabusStore.mappedCaseIDs.isEmpty
                ? "None of the library's cases relate to the topics in your syllabus yet."
                : "No syllabus cases match this search."
        }
        return "No bundled cases match this filter or search. Try another selection."
    }

    private var questionCounts: [String: Int] {
        Dictionary(grouping: quizStore.allQuestions, by: \.caseID).mapValues(\.count)
    }

    private func loadCases() {
        do {
            cases = try CaseRepository.loadCases()
            errorMessage = nil
        }
        catch { errorMessage = error.localizedDescription }
    }
}

