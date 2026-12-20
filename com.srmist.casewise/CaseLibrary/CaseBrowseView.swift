import SwiftUI

/// The Cases tab's default layout: a featured case, then horizontal rows ("shelves") such as
/// Top Cases and Recommended for You. Each row is capped and has a See All page, so the tab
/// never becomes one long list.
struct CaseBrowseView: View {
    let cases: [LegalCase]
    let featured: LegalCase?
    let questionCounts: [String: Int]

    @EnvironmentObject private var progress: ProgressStore
    @Environment(SyllabusStore.self) private var syllabusStore

    private var recommender: CaseRecommender {
        CaseRecommender(completedIDs: progress.completedCaseIDs, bookmarkedIDs: progress.bookmarkedCaseIDs,
                        syllabusIDs: syllabusStore.mappedCaseIDs, questionCounts: questionCounts)
    }

    private var hero: LegalCase? { featured ?? recommender.topCases(cases, limit: 1).first }

    var body: some View {
        let recommendation = recommender.recommended(cases)
        let syllabusCases = cases.filter { syllabusStore.mappedCaseIDs.contains($0.id) }
        let saved = cases.filter { progress.isBookmarked($0.id) }

        VStack(alignment: .leading, spacing: 28) {
            if let hero { FeaturedCaseCard(legalCase: hero) }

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

// MARK: - Featured

/// Large banner for the case of the day.
struct FeaturedCaseCard: View {
    let legalCase: LegalCase
    @EnvironmentObject private var progress: ProgressStore

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Case of the Day", systemImage: "sparkles")
                    .font(.caption.weight(.bold))
                    .textCase(.uppercase)
                    .foregroundStyle(.white.opacity(0.8))
                Spacer()
                if let subject = legalCase.primarySubject {
                    Image(systemName: subject.symbol)
                        .font(.title2)
                        .foregroundStyle(.white.opacity(0.35))
                        .accessibilityHidden(true)
                }
            }
            Spacer(minLength: 24)
            Text(legalCase.title)
                .font(.title2.bold())
                .foregroundStyle(.white)
                .lineLimit(3)
            Text("\(legalCase.courtBadgeText) · \(String(legalCase.year))")
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.75))
            Text(legalCase.summary ?? legalCase.legalPrinciple)
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.85))
                .lineLimit(2)
            HStack(spacing: 10) {
                NavigationLink { CaseDetailView(legalCase: legalCase) } label: {
                    Label("Read Case", systemImage: "book.fill")
                        .font(.headline)
                        .foregroundStyle(.black)
                        .padding(.horizontal, 18)
                        .frame(height: 44)
                        .background(.white, in: .capsule)
                }
                Button { progress.toggleBookmark(for: legalCase.id) } label: {
                    Label(progress.isBookmarked(legalCase.id) ? "In My List" : "My List",
                          systemImage: progress.isBookmarked(legalCase.id) ? "checkmark" : "plus")
                        .font(.headline)
                        .foregroundStyle(.white)
                        .padding(.horizontal, 16)
                        .frame(height: 44)
                        .background(.white.opacity(0.18), in: .capsule)
                }
                .accessibilityLabel(progress.isBookmarked(legalCase.id) ? "Remove bookmark" : "Bookmark case")
            }
            .buttonStyle(.plain)
            .padding(.top, 4)
        }
        .padding(20)
        .frame(maxWidth: .infinity, minHeight: 300, alignment: .leading)
        .background(SubjectArtwork(subject: legalCase.primarySubject, style: .hero))
        .clipShape(.rect(cornerRadius: 24, style: .continuous))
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
                        Text(subtitle).font(.footnote).foregroundStyle(.secondary).lineLimit(1)
                    }
                }
                Spacer()
                if cases.count > 3 {
                    NavigationLink("See All") { CaseShelfListView(title: title, cases: cases) }
                        .font(.subheadline.weight(.medium))
                        .tint(CaseWisePalette.accent)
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
                                        .foregroundStyle(CaseWisePalette.ink.opacity(0.85))
                                        .minimumScaleFactor(0.5)
                                        .lineLimit(1)
                                        .frame(width: 64, height: 170 + 14, alignment: .bottomTrailing)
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
            .contentMargins(.horizontal, 20, for: .scrollContent)
            .padding(.horizontal, -20)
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
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3)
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
            .frame(width: 150, height: 170)
            .clipShape(.rect(cornerRadius: 16, style: .continuous))

            Text(legalCase.primarySubject?.rawValue ?? legalCase.displayCategory)
                .font(.caption.weight(.medium))
                .foregroundStyle(CaseWisePalette.ink)
                .lineLimit(1)
                .padding(.top, 8)
            Text(String(legalCase.year))
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(width: 150, alignment: .leading)
        .contentShape(.rect)
    }
}

/// Subject-tinted background with a large SF Symbol, standing in for case artwork.
struct SubjectArtwork: View {
    enum Style { case hero, poster }
    let subject: LegalSubject?
    let style: Style

    private var colors: [Color] {
        switch subject {
        case .penalCode: [Color(red: 0.45, green: 0.12, blue: 0.16), Color(red: 0.20, green: 0.05, blue: 0.08)]
        case .criminalProcedure: [Color(red: 0.12, green: 0.27, blue: 0.48), Color(red: 0.05, green: 0.11, blue: 0.24)]
        case .evidence: [Color(red: 0.14, green: 0.38, blue: 0.33), Color(red: 0.05, green: 0.17, blue: 0.15)]
        case .constitutional: [Color(red: 0.40, green: 0.30, blue: 0.12), Color(red: 0.18, green: 0.13, blue: 0.05)]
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

    private let columns = [GridItem(.adaptive(minimum: 150), spacing: 14, alignment: .top)]

    var body: some View {
        ScrollView {
            LazyVGrid(columns: columns, spacing: 18) {
                ForEach(cases) { item in
                    NavigationLink { CaseDetailView(legalCase: item) } label: { CasePoster(legalCase: item) }
                        .buttonStyle(.plain)
                }
            }
            .padding(20)
        }
        .background(CaseWisePalette.background)
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
    }
}
