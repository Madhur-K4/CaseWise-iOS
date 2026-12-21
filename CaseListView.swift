import SwiftUI

struct CaseListView: View {
    private let initialTopic: String?

    init(initialTopic: String? = nil) {
        self.initialTopic = initialTopic
        _selectedTopic = State(initialValue: initialTopic ?? "All topics")
    }

    @EnvironmentObject private var progress: ProgressStore
    @State private var cases: [LegalCase] = []
    @State private var searchText = ""
    @State private var selectedTopic = "All topics"
    @State private var bookmarksOnly = false
    @State private var errorMessage: String?

    private var topics: [String] { ["All topics"] + Array(Set(cases.flatMap { [$0.displayCategory] + $0.subjects.map(\.rawValue) })).sorted() }
    private var filteredCases: [LegalCase] {
        cases.filter { legalCase in
            (selectedTopic == "All topics" || legalCase.belongs(toTopic: selectedTopic)) &&
            (!bookmarksOnly || progress.isBookmarked(legalCase.id)) &&
            (searchText.isEmpty || [legalCase.title, legalCase.topic, legalCase.facts, legalCase.legalIssue, legalCase.legalPrinciple].contains { $0.localizedCaseInsensitiveContains(searchText) })
        }
    }

    var body: some View {
        Group {
                if let errorMessage {
                    ContentUnavailableView("Unable to Load Cases", systemImage: "exclamationmark.triangle", description: Text(errorMessage))
                } else if cases.isEmpty {
                    ProgressView("Loading cases…")
                } else if filteredCases.isEmpty {
                    ContentUnavailableView(searchText.isEmpty ? "No Cases in This Filter" : "No Matching Cases", systemImage: "doc.text.magnifyingglass", description: Text("Try another topic or search term."))
                } else {
                    List(filteredCases) { legalCase in
                        NavigationLink {
                            CaseDetailView(legalCase: legalCase)
                        } label: {
                            HStack(spacing: 12) {
                                VStack(alignment: .leading, spacing: 8) {
                                    Text(legalCase.title).font(.headline)
                                    Text("\(String(legalCase.year)) • \(legalCase.displayCategory)").font(.subheadline).foregroundStyle(.secondary)
                                }
                                Spacer()
                                if progress.isBookmarked(legalCase.id) { Image(systemName: "bookmark.fill").foregroundStyle(CaseWisePalette.accent) }
                                if progress.isCompleted(legalCase.id) { Image(systemName: "checkmark.circle.fill").foregroundStyle(.green) }
                            }.padding(.vertical, 4)
                        }
                    }
                    .listStyle(.insetGrouped)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
            .navigationTitle("Cases")
            .searchable(text: $searchText, prompt: "Search cases, facts, issues")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Picker("Topic", selection: $selectedTopic) {
                            ForEach(topics, id: \.self) { Text($0).tag($0) }
                        }
                        Toggle("Bookmarked only", isOn: $bookmarksOnly)
                    } label: { Label("Filter", systemImage: "line.3.horizontal.decrease.circle") }
                }
            }
            .task { loadCases() }
    }

    private func loadCases() {
        do { cases = try CaseRepository.loadCases(); errorMessage = nil }
        catch { errorMessage = error.localizedDescription }
    }
}
