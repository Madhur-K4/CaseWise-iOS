import SwiftUI

struct StudySubjectItem: Identifiable, Hashable {
    let id: String
    let title: String
    let symbol: String
    let caseCount: Int
    let readCount: Int
}

struct StudyView: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    @EnvironmentObject private var progress: ProgressStore
    @State private var subjects: [StudySubjectItem] = []
    @State private var cases: [LegalCase] = []
    @State private var nextCase: LegalCase?
    @State private var navigateToStudyPlanner = false
    @State private var navigateToCriticalQuiz = false
    @State private var errorMessage: String?

    var body: some View {
        ScrollView(.vertical) {
                VStack(alignment: .leading, spacing: 20) {
                    HStack(spacing: 12) {
                        Button { navigateToStudyPlanner = true } label: { quickCard("Study Planner", icon: "brain.head.profile", colors: SubjectArtwork.colors(for: .criminalProcedure)) }
                        Button { navigateToCriticalQuiz = true } label: { quickCard("Critical Thinking Quiz", icon: "lightbulb", colors: SubjectArtwork.colors(for: .penalCode)) }
                    }
                    .buttonStyle(.plain)
                    .fixedSize(horizontal: false, vertical: true)
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Your Subjects").font(.title3.bold()).foregroundStyle(CaseWisePalette.ink)
                        if let errorMessage { Text(errorMessage).font(.footnote).foregroundStyle(.secondary) }
                        else if subjects.isEmpty { Text("No subjects in the bundled case library.").font(.footnote).foregroundStyle(.secondary) }
                        LazyVGrid(columns: typeSize.cardColumns, spacing: 12) {
                            ForEach(subjects) { subject in
                                NavigationLink { TopicDetailView(topicName: subject.title) } label: { subjectTile(subject) }
                                    .buttonStyle(.plain)
                            }
                        }
                    }
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Continue Learning").font(.title3.bold()).foregroundStyle(CaseWisePalette.ink)
                        if let nextCase {
                            NavigationLink { CaseDetailView(legalCase: nextCase) } label: {
                                HStack(spacing: 12) {
                                    Image(systemName: "doc.text").font(.title3).foregroundStyle(CaseWisePalette.accent).scaledFrame(width: 48, height: 48).background(CaseWisePalette.accent.opacity(0.12)).clipShape(RoundedRectangle(cornerRadius: 12))
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text("Next Case").font(.caption.weight(.bold)).foregroundStyle(.secondary)
                                        Text(nextCase.title).font(.subheadline.weight(.bold)).foregroundStyle(CaseWisePalette.ink).lineLimit(2)
                                        Text(nextCase.displayCategory).font(.caption).foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    Image(systemName: "chevron.right").foregroundStyle(.secondary)
                                }.padding(16).background(CaseWisePalette.card.opacity(0.7), in: .rect(cornerRadius: 20, style: .continuous))
                            }.buttonStyle(.plain)
                        } else if errorMessage == nil {
                            Text(cases.isEmpty ? "No case content is available." : "You have completed all bundled cases.").font(.footnote).foregroundStyle(.secondary)
                        }
                    }
                }.padding(.horizontal, 16).padding(.top, 4).padding(.bottom, 24)
        }
        .scrollIndicators(.hidden)
        .background(CaseWisePalette.background)
        .navigationTitle("Study")
        .toolbarTitleDisplayMode(.inlineLarge)
        .navigationDestination(isPresented: $navigateToStudyPlanner) { StudyPlannerView() }
        .navigationDestination(isPresented: $navigateToCriticalQuiz) { CriticalThinkingQuizView() }
        .task { loadStudyContent() }
    }

    private func subjectTile(_ subject: StudySubjectItem) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Image(systemName: subject.symbol)
                .font(.body.weight(.semibold))
                .foregroundStyle(.white)
                .scaledFrame(width: 36, height: 36)
                .background((LegalSubject(rawValue: subject.title)?.tileColor ?? CaseWisePalette.tileSlate).gradient,
                            in: .rect(cornerRadius: 10, style: .continuous))
            Text(subject.title)
                .font(.headline)
                .foregroundStyle(CaseWisePalette.ink)
                .lineLimit(2)
                .multilineTextAlignment(.leading)
            Spacer(minLength: 0)
            ProgressView(value: Double(subject.readCount), total: Double(max(subject.caseCount, 1)))
                .tint(CaseWisePalette.accent)
            Text("\(subject.readCount) of \(subject.caseCount) cases read")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(16)
        .frame(maxWidth: .infinity, minHeight: 150, alignment: .topLeading)
        .background(CaseWisePalette.card, in: .rect(cornerRadius: 20, style: .continuous))
    }

    private func quickCard(_ title: String, icon: String, colors: [Color]) -> some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 12) {
                Image(systemName: icon).font(.title3).foregroundStyle(.white)
                Text(title).font(.subheadline.weight(.bold)).foregroundStyle(.white).multilineTextAlignment(.leading)
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right").font(.caption.weight(.bold)).foregroundStyle(.white.opacity(0.75))
        }.padding(16).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading).background(LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing), in: .rect(cornerRadius: 20, style: .continuous))
    }

    private func loadStudyContent() {
        do {
            cases = try CaseRepository.loadCases()
            // Subjects come from the statutes each case applies; every case shares one broad category.
            subjects = LegalSubject.allCases.compactMap { subject in
                let matching = cases.filter { $0.subjects.contains(subject) }
                guard !matching.isEmpty else { return nil }
                let read = matching.filter { progress.isCompleted($0.id) }.count
                return StudySubjectItem(id: subject.id, title: subject.rawValue, symbol: subject.symbol,
                                        caseCount: matching.count, readCount: read)
            }
            nextCase = cases.first { !progress.isCompleted($0.id) }
            errorMessage = nil
        } catch { errorMessage = error.localizedDescription }
    }
}

#Preview {
    NavigationStack { StudyView().environmentObject(ProgressStore()) }.environment(SyllabusStore())
}
