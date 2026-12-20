import SwiftUI

/// Case studies and practice questions mapped to one topic of the student's syllabus.
struct SyllabusTopicDetailView: View {
    @EnvironmentObject private var progress: ProgressStore
    @Environment(SyllabusStore.self) private var store
    @State private var cases: [LegalCase] = []
    @State private var questions: [QuizQuestion] = []
    @State private var errorMessage: String?
    let location: SyllabusTopicLocation

    private var mappedCaseIDs: Set<String> { store.caseIDs(inTopic: location.topic.id) }
    private var mappedCases: [LegalCase] { cases.filter { mappedCaseIDs.contains($0.id) } }
    private var questionIDs: [String] { questions.filter { mappedCaseIDs.contains($0.caseID) }.map(\.id) }

    var body: some View {
        ZStack {
            SyllabusTheme.background.ignoresSafeArea()
            VStack(spacing: 0) {
                SyllabusHeader(title: "Topic")
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 16) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text([location.subjectTitle, location.unitTitle].compactMap(\.self).joined(separator: " › "))
                                .font(.caption.weight(.semibold)).foregroundStyle(SyllabusTheme.secondaryText)
                            Text(location.topic.title)
                                .font(.title.weight(.bold)).foregroundStyle(SyllabusTheme.ink)
                            if !location.topic.subtopics.isEmpty {
                                Text(location.topic.subtopics.joined(separator: " · "))
                                    .font(.footnote).foregroundStyle(SyllabusTheme.secondaryText)
                            }
                        }

                        SyllabusCompletionBar(completion: progress.completion(ofMappedCases: mappedCaseIDs))

                        if !questionIDs.isEmpty {
                            NavigationLink { QuizQuestionsView(questionIDs: questionIDs) } label: {
                                Text("Practice this topic (\(questionIDs.count) questions)")
                            }
                            .buttonStyle(SyllabusPrimaryButtonStyle())
                        }

                        Text("Case studies").font(.headline.weight(.bold))
                        if let errorMessage {
                            ErrorBanner(message: errorMessage)
                        } else if mappedCases.isEmpty {
                            Text("No case studies are mapped to this topic yet. Open a case from the Cases tab and choose “Map to syllabus topic”.")
                                .font(.footnote).foregroundStyle(SyllabusTheme.secondaryText)
                        } else {
                            ForEach(mappedCases) { item in
                                NavigationLink { CaseDetailView(legalCase: item) } label: { caseRow(item) }
                                    .buttonStyle(.plain)
                            }
                        }
                    }
                    .padding(.horizontal, 20).padding(.bottom, 24)
                }
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .task {
            do {
                cases = try CaseRepository.loadCases()
                questions = try CaseRepository.loadQuizQuestions()
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }

    private func caseRow(_ item: LegalCase) -> some View {
        HStack(spacing: 12) {
            Image(systemName: progress.isCompleted(item.id) ? "checkmark.circle.fill" : "doc.text")
                .font(.title3)
                .foregroundStyle(progress.isCompleted(item.id) ? Color.green : CaseWisePalette.ink)
            VStack(alignment: .leading, spacing: 4) {
                Text(item.title).font(.subheadline.weight(.bold)).foregroundStyle(.primary)
                    .multilineTextAlignment(.leading)
                Text([item.courtBadgeText, item.judgmentDate ?? String(item.year)].joined(separator: " · "))
                    .font(.caption).foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
        }
        .padding(15)
        .background(CaseWisePalette.card, in: RoundedRectangle(cornerRadius: 16))
    }
}

/// Learning progress across mapped case studies; independent of court-case status.
struct SyllabusCompletionBar: View {
    let completion: SyllabusCompletion

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(completion.hasMappedCases
                     ? "\(completion.completedCases) of \(completion.mappedCases) case studies read"
                     : "No case studies mapped")
                    .font(.footnote.weight(.semibold))
                Spacer()
                if completion.isComplete {
                    Label("Complete", systemImage: "checkmark.circle.fill")
                        .font(.caption.weight(.semibold)).foregroundStyle(SyllabusTheme.success)
                }
            }
            ProgressView(value: completion.fraction).tint(CaseWisePalette.ink)
        }
        .padding(14)
        .background(CaseWisePalette.card, in: RoundedRectangle(cornerRadius: 14))
        .accessibilityElement(children: .combine)
    }
}
