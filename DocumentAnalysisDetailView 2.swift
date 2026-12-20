import SwiftUI

struct DocumentAnalysisDetailView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var progress: ProgressStore
    @State private var cases: [LegalCase] = []
    @State private var loadError: String?

    let documentName: String
    let extractedText: String

    private var exactMatches: [LegalCase] {
        cases.filter { item in
            let text = extractedText
            if text.localizedCaseInsensitiveContains(item.title) { return true }
            if let citation = item.citation, !citation.isEmpty, text.localizedCaseInsensitiveContains(citation) { return true }
            return item.sourceReferences?.contains(where: { !$0.isEmpty && text.localizedCaseInsensitiveContains($0) }) ?? false
        }
    }

    var body: some View {
        ZStack {
            CaseWisePalette.background.ignoresSafeArea()
            VStack(spacing: 0) {

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 16) {
                        Text(documentName).font(.title2.weight(.bold)).fixedSize(horizontal: false, vertical: true)
                        Text("Local text extraction and exact matches against bundled case titles, citations, and source references.")
                            .font(.footnote).foregroundStyle(.secondary).lineSpacing(3)

                        if let loadError {
                            ContentUnavailableView("Case Library Unavailable", systemImage: "exclamationmark.triangle", description: Text(loadError))
                        } else {
                            VStack(alignment: .leading, spacing: 8) {
                                Text("BUNDLED CASE MATCHES").font(.caption2.weight(.bold)).tracking(1).foregroundStyle(.secondary)
                                if exactMatches.isEmpty {
                                    Text("No exact case-title, citation, or source-reference matches were found in the current bundled library.")
                                        .font(.subheadline).foregroundStyle(.secondary).lineSpacing(3)
                                        .padding(16).frame(maxWidth: .infinity, alignment: .leading)
                                        .background(CaseWisePalette.card, in: RoundedRectangle(cornerRadius: 16))
                                } else {
                                    ForEach(exactMatches) { item in
                                        NavigationLink { CaseDetailView(legalCase: item) } label: {
                                            HStack {
                                                VStack(alignment: .leading, spacing: 5) {
                                                    Text(item.title).font(.subheadline.weight(.bold)).foregroundStyle(.primary)
                                                    Text("\(String(item.year)) · \(item.displayCategory)").font(.caption).foregroundStyle(.secondary)
                                                }
                                                Spacer()
                                                Image(systemName: progress.isBookmarked(item.id) ? "bookmark.fill" : "chevron.right").foregroundStyle(.secondary)
                                            }.padding(15).background(CaseWisePalette.card, in: RoundedRectangle(cornerRadius: 15))
                                        }.buttonStyle(.plain)
                                    }
                                }
                            }
                        }

                        VStack(alignment: .leading, spacing: 8) {
                            Text("EXTRACTED TEXT").font(.caption2.weight(.bold)).tracking(1).foregroundStyle(.secondary)
                            Text(extractedText).font(.footnote).lineSpacing(3).textSelection(.enabled)
                                .frame(maxWidth: .infinity, alignment: .leading).padding(15)
                                .background(CaseWisePalette.card, in: RoundedRectangle(cornerRadius: 15))
                        }

                        Text("This offline screen reports exact text matches only. It does not determine legal relevance or provide legal advice.")
                            .font(.caption2).foregroundStyle(.secondary).lineSpacing(3)
                    }.padding(.horizontal, 20).padding(.bottom, 24)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                Button { dismiss() } label: {
                    Text("Done").font(.callout.weight(.semibold)).foregroundStyle(.white)
                        .frame(maxWidth: .infinity).frame(height: 52).background(CaseWisePalette.primaryFill, in: Capsule())
                }.padding(.horizontal, 20).padding(.vertical, 12)
            }
        }
        .navigationTitle("Document Analysis")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            do { cases = try CaseRepository.loadCases() }
            catch { loadError = error.localizedDescription }
        }
    }
}

#Preview {
    NavigationStack {
        DocumentAnalysisDetailView(documentName: "Sample text file", extractedText: "Sample extracted text.")
            .environmentObject(ProgressStore())
            .environment(SyllabusStore())
    }
}
