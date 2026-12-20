import Foundation
import SwiftUI

/// Places Home can push to from its quick actions.
enum HomeRoute: Hashable {
    case quiz, planner, vault, saved
}

struct DashboardView: View {
    @Binding var selectedTab: AppTab
    @EnvironmentObject private var progress: ProgressStore
    @Environment(DailyCaseController.self) private var dailyCase
    @AppStorage(AppSession.profileNameKey) private var profileName = ""
    @State private var availableCases: [LegalCase] = []
    @State private var dashboardError: String?
    @State private var selectedLegalCase: LegalCase?
    @State private var route: HomeRoute?
    @State private var showStreak = false

    /// The first unread case that isn't already shown as the Case of the Day.
    private var nextCase: LegalCase? {
        availableCases.first { !progress.isCompleted($0.id) && $0.id != todayCase?.id }
            ?? availableCases.first { !progress.isCompleted($0.id) } ?? availableCases.first
    }

    /// Today's Case of the Day (also shown by the widget), else the latest judgment.
    private var todayCase: LegalCase? {
        dailyCase.todayCase ?? availableCases.max { $0.sortDate < $1.sortDate }
    }

    /// Unread cases after today's, newest first, for the Up Next row.
    private var upNext: [LegalCase] {
        availableCases
            .filter { $0.id != todayCase?.id && !progress.isCompleted($0.id) }
            .sorted { $0.sortDate > $1.sortDate }
    }

    private var completedCount: Int {
        availableCases.filter { progress.isCompleted($0.id) }.count
    }

    private var completionFraction: Double {
        availableCases.isEmpty ? 0 : Double(completedCount) / Double(availableCases.count)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                header
                caseOfTheDay
                progressGlance
                continueLearning
                quickActions
                upNextRow
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 32)
        }
        .scrollIndicators(.hidden)
        .background(CaseWisePalette.background)
        .toolbar(.hidden, for: .navigationBar)
        .task { loadDashboardData() }
        .navigationDestination(item: $selectedLegalCase) { legalCase in
            CaseDetailView(legalCase: legalCase)
        }
        .navigationDestination(item: $route) { route in
            switch route {
            case .quiz: SubjectWiseQuizSelectionView()
            case .planner: StudyPlannerView()
            case .vault: VaultView()
            case .saved:
                CaseCollectionView(title: "Saved Cases",
                                   cases: availableCases.filter { progress.isBookmarked($0.id) },
                                   emptyTitle: "No Saved Cases",
                                   emptyMessage: "Cases you bookmark appear here.",
                                   emptySymbol: "bookmark")
            }
        }
        .sheet(isPresented: $showStreak) {
            NavigationStack { StreakDetailView() }
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
        }
    }

    // MARK: Header

    private var header: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(Date.now.formatted(.dateTime.weekday(.wide).day().month(.wide)).uppercased())
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.secondary)
                Text(greeting)
                    .font(.largeTitle.bold())
                    .foregroundStyle(CaseWisePalette.ink)
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
            }
            Spacer(minLength: 0)
            Button { selectedTab = .profile } label: {
                ProfileAvatar(name: profileName, size: 44)
            }
            .buttonStyle(.plain)
            .glassEffect(.regular.interactive(), in: .circle)
            .accessibilityLabel("Profile")
        }
    }

    private var greeting: String {
        let hour = Calendar.current.component(.hour, from: .now)
        let salutation = hour < 12 ? "Good morning" : (hour < 17 ? "Good afternoon" : "Good evening")
        let firstName = profileName.split(separator: " ").first.map(String.init) ?? ""
        return firstName.isEmpty ? salutation : "\(salutation), \(firstName)"
    }

    // MARK: Case of the day

    @ViewBuilder private var caseOfTheDay: some View {
        VStack(alignment: .leading, spacing: 12) {
            HomeSectionHeader(title: "Case of the Day")
            if let dashboardError {
                Text(dashboardError).font(.footnote).foregroundStyle(.secondary)
            } else if let todayCase {
                TodayCaseCard(legalCase: todayCase) { selectedLegalCase = todayCase }
            } else {
                Text("No case records are available.").font(.footnote).foregroundStyle(.secondary)
            }
        }
    }

    // MARK: Progress

    private var progressGlance: some View {
        HStack(spacing: 10) {
            Button { showStreak = true } label: {
                GlanceTile(value: "\(progress.currentStreakDays)", label: "Day streak") {
                    Image(systemName: "flame.fill").foregroundStyle(.orange)
                }
            }
            .accessibilityLabel("Learning streak, \(progress.currentStreakDays) days")

            Button { selectedTab = .cases } label: {
                GlanceTile(value: "\(completedCount)/\(availableCases.count)", label: "Cases read") {
                    ProgressRing(fraction: completionFraction)
                }
            }
            .accessibilityLabel("\(completedCount) of \(availableCases.count) cases read")

            Button { route = .saved } label: {
                GlanceTile(value: "\(progress.bookmarkedCaseIDs.count)", label: "Saved") {
                    Image(systemName: "bookmark.fill").foregroundStyle(CaseWisePalette.accent)
                }
            }
            .accessibilityLabel("\(progress.bookmarkedCaseIDs.count) saved cases")
        }
        .buttonStyle(.plain)
    }

    // MARK: Continue learning

    private var continueLearning: some View {
        VStack(alignment: .leading, spacing: 12) {
            HomeSectionHeader(title: "Continue Learning")

            Button { selectedLegalCase = nextCase } label: {
                HStack(spacing: 14) {
                    SubjectArtwork(subject: nextCase?.primarySubject, style: .poster)
                        .overlay {
                            Image(systemName: "play.fill").font(.title3).foregroundStyle(.white)
                        }
                        .frame(width: 64, height: 64)
                        .clipShape(.rect(cornerRadius: 14, style: .continuous))
                    VStack(alignment: .leading, spacing: 4) {
                        Text(nextCase?.primarySubject?.rawValue ?? nextCase?.displayCategory ?? "Case Study")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                        Text(nextCase?.title ?? "No case available")
                            .font(.headline)
                            .foregroundStyle(CaseWisePalette.ink)
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)
                        ProgressView(value: completionFraction)
                            .tint(CaseWisePalette.ink)
                            .padding(.top, 2)
                    }
                    Image(systemName: "chevron.right")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.tertiary)
                }
                .padding(14)
                .homeCard()
            }
            .buttonStyle(.plain)
            .disabled(nextCase == nil)
            .accessibilityLabel("Continue learning: \(nextCase?.title ?? "No case available")")
        }
    }

    // MARK: Quick actions

    private var quickActions: some View {
        VStack(alignment: .leading, spacing: 12) {
            HomeSectionHeader(title: "Quick Actions")
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                QuickActionTile(title: "Take a Quiz", detail: "By subject", symbol: "checklist", tint: .purple) { route = .quiz }
                QuickActionTile(title: "Study Plan", detail: "Today’s goal", symbol: "calendar", tint: .orange) { route = .planner }
                QuickActionTile(title: "Browse Cases", detail: "\(availableCases.count) judgments", symbol: "books.vertical.fill", tint: CaseWisePalette.accent) { selectedTab = .cases }
                QuickActionTile(title: "Upload Notes", detail: "To your Vault", symbol: "arrow.up.doc.fill", tint: .teal) { route = .vault }
            }
        }
    }

    // MARK: Up next

    @ViewBuilder private var upNextRow: some View {
        if !upNext.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                HomeSectionHeader(title: "Up Next") {
                    Button("See All") { selectedTab = .cases }
                        .font(.subheadline.weight(.medium))
                        .tint(CaseWisePalette.accent)
                }
                ScrollView(.horizontal) {
                    LazyHStack(alignment: .top, spacing: 12) {
                        ForEach(upNext.prefix(8)) { item in
                            Button { selectedLegalCase = item } label: { CasePoster(legalCase: item) }
                                .buttonStyle(.plain)
                                .accessibilityLabel(item.title)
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

    private func loadDashboardData() {
        do {
            availableCases = try CaseRepository.loadCases()
            dashboardError = nil
        } catch {
            dashboardError = error.localizedDescription
        }
    }
}

// MARK: - Home building blocks

/// Dark banner for today's case, with Read and Bookmark actions.
private struct TodayCaseCard: View {
    let legalCase: LegalCase
    let onOpen: () -> Void
    @EnvironmentObject private var progress: ProgressStore

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text(legalCase.primarySubject?.rawValue.uppercased() ?? legalCase.displayCategory.uppercased())
                    .font(.caption.weight(.bold))
                    .tracking(0.6)
                    .foregroundStyle(.white.opacity(0.75))
                Spacer()
                Button { progress.toggleBookmark(for: legalCase.id) } label: {
                    Image(systemName: progress.isBookmarked(legalCase.id) ? "bookmark.fill" : "bookmark")
                        .font(.body)
                        .foregroundStyle(.white)
                        .frame(width: 44, height: 44)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .padding(.trailing, -10)
                .padding(.vertical, -10)
                .accessibilityLabel(progress.isBookmarked(legalCase.id) ? "Remove bookmark" : "Bookmark case")
            }
            Text(legalCase.title)
                .font(.title2.bold())
                .foregroundStyle(.white)
                .lineLimit(3)
                .multilineTextAlignment(.leading)
            Text(legalCase.summary ?? legalCase.legalPrinciple)
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.8))
                .lineLimit(2)
            HStack {
                Label("\(legalCase.courtBadgeText) · \(String(legalCase.year))", systemImage: "building.columns")
                    .font(.footnote)
                    .foregroundStyle(.white.opacity(0.7))
                    .lineLimit(1)
                Spacer(minLength: 8)
                Button("Read case", action: onOpen)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.black)
                    .padding(.horizontal, 16)
                    .frame(height: 40)
                    .background(.white, in: .capsule)
                    .buttonStyle(.plain)
            }
            .padding(.top, 6)
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(SubjectArtwork(subject: legalCase.primarySubject, style: .hero))
        .clipShape(.rect(cornerRadius: 24, style: .continuous))
        .contentShape(.rect(cornerRadius: 24))
        .onTapGesture(perform: onOpen)
    }
}

struct HomeSectionHeader<Trailing: View>: View {
    let title: String
    @ViewBuilder var trailing: Trailing

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .font(.title3.bold())
                .foregroundStyle(CaseWisePalette.ink)
            Spacer()
            trailing
        }
    }
}

extension HomeSectionHeader where Trailing == EmptyView {
    init(title: String) {
        self.init(title: title) { EmptyView() }
    }
}

/// One metric in the progress glance: an icon, a value and a label, stacked.
private struct GlanceTile<Icon: View>: View {
    let value: String
    let label: String
    @ViewBuilder var icon: Icon

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            icon
                .font(.title3)
                .frame(width: 28, height: 28)
            VStack(alignment: .leading, spacing: 0) {
                Text(value)
                    .font(.title3.bold().monospacedDigit())
                    .foregroundStyle(CaseWisePalette.ink)
                    .contentTransition(.numericText())
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Text(label)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .homeCard()
    }
}

private struct ProgressRing: View {
    let fraction: Double

    var body: some View {
        ZStack {
            Circle().stroke(Color.primary.opacity(0.08), lineWidth: 4)
            Circle()
                .trim(from: 0, to: fraction)
                .stroke(Color.green, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                .rotationEffect(.degrees(-90))
        }
        .padding(2)
        .animation(.snappy, value: fraction)
    }
}

private struct QuickActionTile: View {
    let title: String
    let detail: String
    let symbol: String
    let tint: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 10) {
                Image(systemName: symbol)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(.white)
                    .frame(width: 36, height: 36)
                    .background(tint.gradient, in: .rect(cornerRadius: 10, style: .continuous))
                VStack(alignment: .leading, spacing: 1) {
                    Text(title).font(.subheadline.weight(.semibold)).foregroundStyle(CaseWisePalette.ink)
                    Text(detail).font(.caption).foregroundStyle(.secondary)
                }
                .lineLimit(1)
                .minimumScaleFactor(0.85)
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .homeCard()
        }
        .buttonStyle(.plain)
    }
}

/// Circular avatar showing the profile photo, the profile initial, or a person symbol.
struct ProfileAvatar: View {
    let name: String
    var size: CGFloat = 40
    @AppStorage(AppSession.profilePhotoKey) private var photoData: Data?

    private var initial: String? {
        name.trimmingCharacters(in: .whitespaces).first.map { String($0).uppercased() }
    }

    var body: some View {
        ZStack {
            if let photoData, let image = UIImage(data: photoData) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                LinearGradient(colors: [Color(white: 0.62), Color(white: 0.45)], startPoint: .top, endPoint: .bottom)
                if let initial {
                    Text(initial)
                        .font(.system(size: size * 0.42, weight: .semibold, design: .rounded))
                        .foregroundStyle(.white)
                } else {
                    Image(systemName: "person.fill")
                        .font(.system(size: size * 0.46))
                        .foregroundStyle(.white)
                }
            }
        }
        .frame(width: size, height: size)
        .clipShape(.circle)
        .accessibilityHidden(true)
    }
}

extension View {
    /// White rounded card used on the Home and Profile tabs.
    func homeCard() -> some View {
        background(CaseWisePalette.card, in: .rect(cornerRadius: 20, style: .continuous))
    }
}

#Preview {
    NavigationStack { DashboardView(selectedTab: .constant(.home)).environmentObject(ProgressStore()) }
        .environment(SyllabusStore())
        .environment(DailyCaseController())
}
