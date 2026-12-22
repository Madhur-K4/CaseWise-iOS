import SwiftUI

struct CaseDetailView: View {
    @EnvironmentObject private var progress: ProgressStore
    @Environment(GeneratedQuizStore.self) private var quizStore
    @State private var questionIDs: [String] = []
    @State private var showFullSummary = false
    let legalCase: LegalCase

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                CaseHeader(legalCase: legalCase)

                if let summary = legalCase.summary, !summary.isEmpty {
                    atAGlance(summary)
                }

                CaseAnalysisView(legalCase: legalCase)

                VStack(spacing: 10) {
                    if !questionIDs.isEmpty {
                        NavigationLink {
                            QuizQuestionsView(questionIDs: questionIDs)
                        } label: {
                            CaseActionRow(symbol: "questionmark.circle.fill", title: "Practice Questions",
                                          detail: "\(questionIDs.count) question\(questionIDs.count == 1 ? "" : "s") on this case")
                        }
                    }
                    NavigationLink {
                        FullCaseStudyView(legalCase: legalCase)
                    } label: {
                        CaseActionRow(symbol: "book.pages.fill", title: "Full Case Study",
                                      detail: "Facts, arguments and the court’s reasoning")
                    }
                }
                .buttonStyle(.plain)

                CaseSyllabusSection(legalCase: legalCase)
                CaseSourceReferencesCard(legalCase: legalCase)
            }
            .padding(20)
            .padding(.bottom, 24)
        }
        .scrollIndicators(.hidden)
        .background(CaseWisePalette.background)
        .navigationTitle("Case Study")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            questionIDs = ((try? await quizStore.ensureQuestions(for: legalCase)) ?? []).map(\.id)
        }
        .onAppear { progress.beginStudySession(category: "Case Analysis & Summaries") }
        .onDisappear { progress.endStudySession() }
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button { progress.toggleBookmark(for: legalCase.id) } label: {
                    Image(systemName: progress.isBookmarked(legalCase.id) ? "bookmark.fill" : "bookmark")
                }
                .accessibilityLabel(progress.isBookmarked(legalCase.id) ? "Remove bookmark" : "Bookmark case")
                Button { progress.markCaseCompleted(legalCase.id) } label: {
                    Image(systemName: progress.isCompleted(legalCase.id) ? "checkmark.circle.fill" : "checkmark.circle")
                }
                .accessibilityLabel("Mark case as read")
            }
        }
    }

    private func atAGlance(_ summary: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("At a Glance", systemImage: "text.alignleft")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)
            Text(summary)
                .font(.body)
                .lineLimit(showFullSummary ? nil : 4)
                .fixedSize(horizontal: false, vertical: true)
                .textSelection(.enabled)
            Button(showFullSummary ? "Show less" : "Read more") {
                withAnimation(.snappy) { showFullSummary.toggle() }
            }
            .font(.subheadline.weight(.medium))
            .buttonStyle(.borderless)
            .tint(CaseWisePalette.accent)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(CaseWisePalette.card, in: .rect(cornerRadius: 20, style: .continuous))
    }
}

/// Title block shared by the case screens: subject, title, court and date, and subject chips.
struct CaseHeader: View {
    let legalCase: LegalCase

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(legalCase.displayCategory.uppercased())
                .font(.caption.weight(.semibold))
                .tracking(0.8)
                .foregroundStyle(.secondary)
            Text(legalCase.title)
                .font(.title2.bold())
                .foregroundStyle(CaseWisePalette.ink)
                .fixedSize(horizontal: false, vertical: true)
            Label([legalCase.courtBadgeText, legalCase.judgmentDate ?? String(legalCase.year)].joined(separator: " · "),
                  systemImage: "building.columns")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            if !legalCase.subjects.isEmpty {
                ScrollView(.horizontal) {
                    HStack(spacing: 6) {
                        ForEach(legalCase.subjects) { subject in
                            Label(subject.rawValue, systemImage: subject.symbol)
                                .font(.footnote.weight(.medium))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(CaseWisePalette.chip, in: .capsule)
                        }
                    }
                }
                .scrollIndicators(.hidden)
                .padding(.top, 4)
            }
        }
    }
}

/// A tappable row leading to more on the case.
struct CaseActionRow: View {
    let symbol: String
    let title: String
    let detail: String

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: symbol)
                .font(.title3)
                .foregroundStyle(CaseWisePalette.accent)
                .frame(width: 32)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.headline).foregroundStyle(CaseWisePalette.ink)
                Text(detail).font(.footnote).foregroundStyle(.secondary).lineLimit(1)
            }
            Spacer(minLength: 8)
            Image(systemName: "chevron.right")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.tertiary)
        }
        .padding(16)
        .background(CaseWisePalette.card, in: .rect(cornerRadius: 18, style: .continuous))
        .contentShape(.rect)
    }
}

/// Detailed reading view backed only by fields present in the bundled legal case record.
/// Sections start collapsed (except the facts) so the page stays short; missing sections are
/// listed once at the end instead of each taking a card.
struct FullCaseStudyView: View {
    @EnvironmentObject private var progress: ProgressStore
    @State private var expanded: Set<String> = ["Facts"]
    let legalCase: LegalCase

    private var directSourceURL: URL? {
        guard let url = URL(string: legalCase.sourceURL),
              url.scheme == "https",
              let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
              components.path.trimmingCharacters(in: CharacterSet(charactersIn: "/")).isEmpty == false
        else { return nil }
        return url
    }

    private var sections: [(title: String, symbol: String, text: String?)] {
        [
            ("Background", "text.alignleft", legalCase.summary.flatMap { $0.isEmpty ? nil : $0 }),
            ("Facts", "doc.text", legalCase.facts),
            ("Legal Principle", "scalemass", legalCase.legalPrinciple.isEmpty ? nil : legalCase.legalPrinciple),
            ("Procedural History", "arrow.triangle.turn.up.right.diamond", legalCase.proceduralHistory),
            ("Arguments", "person.2.wave.2", legalCase.arguments),
            ("Legal Questions", "questionmark.bubble", legalCase.issues?.joined(separator: "\n") ?? legalCase.legalIssue),
            ("Court’s Reasoning", "brain", legalCase.courtReasoning),
            ("Judgment and Outcome", "checkmark.seal", legalCase.judgment),
            ("Statutory Provisions", "text.book.closed", legalCase.relevantStatutes.flatMap { $0.isEmpty ? nil : $0.joined(separator: "\n") }),
            ("Citation", "quote.opening", legalCase.allCitations.isEmpty ? nil : legalCase.allCitations.joined(separator: "\n")),
        ]
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                CaseHeader(legalCase: legalCase)

                HStack {
                    Spacer()
                    Button(expanded.count == available.count ? "Collapse All" : "Expand All") {
                        withAnimation(.snappy) {
                            expanded = expanded.count == available.count ? [] : Set(available.map(\.title))
                        }
                    }
                    .font(.subheadline.weight(.medium))
                    .buttonStyle(.borderless)
                    .tint(CaseWisePalette.accent)
                }

                VStack(spacing: 0) {
                    ForEach(Array(available.enumerated()), id: \.element.title) { index, section in
                        if index > 0 { Divider().padding(.leading, 52) }
                        collapsibleSection(section.title, symbol: section.symbol, text: section.text ?? "")
                    }
                }
                .background(CaseWisePalette.card, in: .rect(cornerRadius: 20, style: .continuous))

                if let directSourceURL {
                    Link(destination: directSourceURL) {
                        CaseActionRow(symbol: "arrow.up.right.square.fill", title: "Open Case Source",
                                      detail: directSourceURL.host() ?? "Official source")
                    }
                    .buttonStyle(.plain)
                }

                let missing = sections.filter { $0.text == nil }.map(\.title) + (directSourceURL == nil ? ["Full judgment source"] : [])
                Text(missing.isEmpty
                     ? "This offline record contains only the material shown above."
                     : "Not in this offline record: \(missing.joined(separator: ", ")). Missing details have not been reconstructed.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(20)
            .padding(.bottom, 28)
        }
        .scrollIndicators(.hidden)
        .background(CaseWisePalette.background)
        .navigationTitle("Full Case Study")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button { progress.toggleBookmark(for: legalCase.id) } label: {
                    Image(systemName: progress.isBookmarked(legalCase.id) ? "bookmark.fill" : "bookmark")
                }
                .accessibilityLabel(progress.isBookmarked(legalCase.id) ? "Remove bookmark" : "Bookmark case")
                Button { progress.markCaseCompleted(legalCase.id) } label: {
                    Image(systemName: progress.isCompleted(legalCase.id) ? "checkmark.circle.fill" : "checkmark.circle")
                }
                .accessibilityLabel(progress.isCompleted(legalCase.id) ? "Case completed" : "Mark case as read")
            }
        }
        .onAppear { progress.beginStudySession(category: "Case Analysis & Summaries") }
        .onDisappear { progress.endStudySession() }
    }

    private var available: [(title: String, symbol: String, text: String?)] { sections.filter { $0.text != nil } }

    private func collapsibleSection(_ title: String, symbol: String, text: String) -> some View {
        let isOpen = expanded.contains(title)
        return VStack(alignment: .leading, spacing: 10) {
            Button {
                withAnimation(.snappy) {
                    if isOpen { expanded.remove(title) } else { expanded.insert(title) }
                }
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: symbol)
                        .font(.body)
                        .foregroundStyle(CaseWisePalette.accent)
                        .frame(width: 24)
                    Text(title).font(.headline).foregroundStyle(CaseWisePalette.ink)
                    Spacer()
                    Image(systemName: "chevron.down")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.tertiary)
                        .rotationEffect(.degrees(isOpen ? 0 : -90))
                }
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityValue(isOpen ? "Expanded" : "Collapsed")

            if isOpen {
                Text(text)
                    .font(.body)
                    .lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)
                    .textSelection(.enabled)
                    .padding(.leading, 36)
                    .transition(.opacity)
            }
        }
        .padding(16)
    }
}
