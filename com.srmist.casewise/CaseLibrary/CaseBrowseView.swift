import SwiftUI

/// The Cases tab's default layout: horizontal rows ("shelves") such as
/// Top Cases and Recommended for You. Each row is capped and has a See All page, so the tab
/// never becomes one long list.
struct CaseBrowseView: View {
    let cases: [LegalCase]
    let questionCounts: [String: Int]

    @EnvironmentObject private var progress: ProgressStore
    @Environment(SyllabusStore.self) private var syllabusStore

    private var recommender: CaseRecommender {
        CaseRecommender(completedIDs: progress.completedCaseIDs, bookmarkedIDs: progress.bookmarkedCaseIDs,
                        syllabusIDs: syllabusStore.mappedCaseIDs, questionCounts: questionCounts)
    }

    var body: some View {
        let recommendation = recommender.recommended(cases)
        let syllabusCases = cases.filter { syllabusStore.mappedCaseIDs.contains($0.id) }
        let saved = cases.filter { progress.isBookmarked($0.id) }

        VStack(alignment: .leading, spacing: 32) {
            CaseShelf(title: "Top Cases", subtitle: "Most cited and most practised",
                      cases: recommender.topCases(cases), ranked: true)

            if !recommendation.cases.isEmpty {
                CaseShelf(title: "Recommended for You",
                          subtitle: recommendation.because.map { "Because you read \(shortTitle($0))" }
                              ?? (syllabusCases.isEmpty ? "Start with these" : "Picked from your syllabus"),
                          cases: recommendation.cases)
            }
            if !syllabusCases.isEmpty {
                CaseShelf(title: "From Your Syllabus", subtitle: "Mapped to your topics", cases: syllabusCases)
            }
            if !saved.isEmpty {
                CaseShelf(title: "My List", subtitle: "Cases you saved", cases: saved)
            }
            ForEach(LegalSubject.allCases) { subject in
                let subjectCases = cases.filter { $0.subjects.contains(subject) }
                if subjectCases.count > 1 {
                    CaseShelf(title: subject.rawValue, subtitle: subject.statuteSummary, cases: subjectCases)
                }
            }
            CaseShelf(title: "Recently Decided", subtitle: "Latest judgments first",
                      cases: cases.sorted { $0.sortDate > $1.sortDate })
        }
    }

    private func shortTitle(_ item: LegalCase) -> String {
        item.title.components(separatedBy: " v").first?.trimmingCharacters(in: .whitespaces) ?? item.title
    }
}

// MARK: - Shelf

/// One horizontal row of case posters with a See All link.
struct CaseShelf: View {
    let title: String
    var subtitle: String? = nil
    let cases: [LegalCase]
    /// Shows a large rank number beside each poster, like a Top 10 row.
    var ranked = false
    var limit = 10

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.title3.bold()).foregroundStyle(CaseWisePalette.ink)
                    if let subtitle {
                        Text(subtitle).font(.footnote).foregroundStyle(.secondary)
                    }
                }
                Spacer()
                if cases.count > 3 {
                    NavigationLink("See All") { CaseShelfListView(title: title, cases: cases) }
                        .buttonStyle(TextLinkButtonStyle())
                }
            }

            ScrollView(.horizontal) {
                LazyHStack(alignment: .top, spacing: ranked ? 4 : 12) {
                    ForEach(Array(cases.prefix(limit).enumerated()), id: \.element.id) { index, item in
                        NavigationLink { CaseDetailView(legalCase: item) } label: {
                            HStack(alignment: .top, spacing: -12) {
                                if ranked {
                                    // Decorative, so a fixed size is fine; the label carries the rank.
                                    Text("\(index + 1)")
                                        .font(.system(size: 96, weight: .black, design: .rounded))
                                        .foregroundStyle(CaseWisePalette.accent)
                                        .minimumScaleFactor(0.5)
                                        .lineLimit(1)
                                        .scaledFrame(width: 64, height: 170 + 14, maxScale: 1.5, alignment: .bottomTrailing)
                                        .accessibilityHidden(true)
                                }
                                CasePoster(legalCase: item)
                            }
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(ranked ? "Number \(index + 1): \(item.title)" : item.title)
                    }
                }
                .scrollTargetLayout()
            }
            .scrollIndicators(.hidden)
            .scrollTargetBehavior(.viewAligned)
            .contentMargins(.horizontal, 16, for: .scrollContent)
            .padding(.horizontal, -16)
        }
    }
}

/// A portrait case card for shelves.
struct CasePoster: View {
    let legalCase: LegalCase
    @EnvironmentObject private var progress: ProgressStore

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ZStack(alignment: .topLeading) {
                SubjectArtwork(subject: legalCase.primarySubject, style: .poster)
                VStack(alignment: .leading) {
                    HStack {
                        Text(legalCase.resolvedCourtType == .supremeCourt ? "SC" : "HC")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(.black.opacity(0.25), in: .capsule)
                        Spacer()
                        if progress.isCompleted(legalCase.id) {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(.white)
                                .accessibilityLabel("Read")
                        } else if progress.isBookmarked(legalCase.id) {
                            Image(systemName: "bookmark.fill")
                                .foregroundStyle(.white)
                                .accessibilityLabel("Saved")
                        }
                    }
                    .font(.footnote)
                    Spacer()
                    Text(legalCase.title)
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(.white)
                        .lineLimit(3)
                        .multilineTextAlignment(.leading)
                }
                .padding(12)
            }
            .scaledFrame(width: 150, height: 170, maxScale: 1.5)
            .clipShape(.rect(cornerRadius: 20, style: .continuous))

            Text(legalCase.primarySubject?.rawValue ?? legalCase.displayCategory)
                .font(.caption.weight(.medium))
                .foregroundStyle(CaseWisePalette.ink)
                .lineLimit(1)
                .scaledWidth(150, maxScale: 1.5)
                .padding(.top, 8)
            Text(String(legalCase.year))
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .contentShape(.rect)
    }
}

extension LegalSubject {
    /// Icon tile colour, in the same family as the subject's case covers.
    var tileColor: Color {
        switch self {
        case .penalCode: CaseWisePalette.tileSlate
        case .criminalProcedure: CaseWisePalette.tileTerracotta
        case .evidence: CaseWisePalette.tileSage
        case .constitutional: CaseWisePalette.tileOchre
        }
    }
}

/// Subject-tinted background with a large SF Symbol, standing in for case artwork.
struct SubjectArtwork: View {
    enum Style { case hero, poster }
    let subject: LegalSubject?
    let style: Style

    private var colors: [Color] { Self.colors(for: subject) }

    /// The gradient for a subject, also used by the Study tab's shortcut cards.
    static func colors(for subject: LegalSubject?) -> [Color] {
        switch subject {
        case .penalCode: [Color(red: 0.184, green: 0.322, blue: 0.400), Color(red: 0.090, green: 0.161, blue: 0.200)]
        case .criminalProcedure: [Color(red: 0.584, green: 0.255, blue: 0.165), Color(red: 0.290, green: 0.125, blue: 0.082)]
        case .evidence: [Color(red: 0.169, green: 0.373, blue: 0.345), Color(red: 0.082, green: 0.184, blue: 0.173)]
        case .constitutional: [Color(red: 0.490, green: 0.396, blue: 0.188), Color(red: 0.243, green: 0.196, blue: 0.094)]
        case nil: [Color(white: 0.3), Color(white: 0.12)]
        }
    }

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing)
            Image(systemName: subject?.symbol ?? "building.columns")
                .font(.system(size: style == .hero ? 160 : 90, weight: .bold))
                .foregroundStyle(.white.opacity(0.07))
                .offset(x: 24, y: 24)
                .accessibilityHidden(true)
        }
    }
}

/// Full list behind a shelf's See All.
struct CaseShelfListView: View {
    let title: String
    let cases: [LegalCase]

    private let columns = [GridItem(.adaptive(minimum: 150), spacing: 12, alignment: .top)]

    var body: some View {
        ScrollView {
            LazyVGrid(columns: columns, spacing: 16) {
                ForEach(cases) { item in
                    NavigationLink { CaseDetailView(legalCase: item) } label: { CasePoster(legalCase: item) }
                        .buttonStyle(.plain)
                }
            }
            .padding(16)
        }
        .background(CaseWisePalette.background)
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
    }
}
