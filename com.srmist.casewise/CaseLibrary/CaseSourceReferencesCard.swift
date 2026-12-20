import SwiftUI

/// Official court, judgment, statutory and citation references for a case. Shows only what
/// the bundled record contains. Collapsed by default so it doesn't lengthen the case page.
struct CaseSourceReferencesCard: View {
    let legalCase: LegalCase
    @State private var isExpanded = false

    var body: some View {
        DisclosureGroup(isExpanded: $isExpanded) {
            VStack(alignment: .leading, spacing: 12) {
                if let references = legalCase.sourceReferences, !references.isEmpty {
                    group("Court and judgment", references)
                } else {
                    let fallback = [legalCase.court, legalCase.judgmentDate.map { "Judgment dated \($0)" }].compactMap(\.self)
                    if !fallback.isEmpty { group("Court and judgment", fallback) }
                }
                if let judges = legalCase.judges, !judges.isEmpty {
                    group("Bench", judges)
                }
                if let counsel = legalCase.counsel, !counsel.isEmpty {
                    group("Counsel", counsel)
                }
                if !legalCase.allCitations.isEmpty {
                    group("Citations", legalCase.allCitations)
                }
                if let url = legalCase.officialSourceURL {
                    Link(destination: url) {
                        Label("Open official judgment", systemImage: "arrow.up.right.square")
                            .font(.subheadline.weight(.semibold))
                    }
                    .tint(CaseWisePalette.accent)
                    .accessibilityHint(url.host() ?? "")
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, 12)
        } label: {
            Label("Sources and Bench", systemImage: "books.vertical")
                .font(.headline)
                .foregroundStyle(CaseWisePalette.ink)
        }
        .tint(.secondary)
        .padding(16)
        .background(CaseWisePalette.card, in: .rect(cornerRadius: 18, style: .continuous))
    }

    private func group(_ title: String, _ lines: [String]) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title.uppercased())
                .font(.caption2.weight(.bold)).tracking(0.8).foregroundStyle(.secondary)
            ForEach(lines, id: \.self) { line in
                Text(line).font(.footnote)
                    .textSelection(.enabled).fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}
