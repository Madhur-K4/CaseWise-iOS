import SwiftUI

/// Sets up a mixed critical-thinking quiz, then runs it one question at a time with
/// answers revealed at the end.
struct CriticalThinkingQuizView: View {
    @EnvironmentObject private var progress: ProgressStore
    @Environment(\.dismiss) private var dismiss
    @State private var allQuestions: [QuizQuestion] = []
    @State private var casesByID: [String: LegalCase] = [:]
    @State private var errorMessage: String?
    @State private var selectedQuestionCount = 10
    @State private var session: QuizSessionConfig?
    @State private var navigateToSubjectSelection = false

    private var countChoices: [Int] {
        let choices = [5, 10, 15, 20].filter { $0 <= allQuestions.count }
        return choices.isEmpty ? [allQuestions.count] : choices
    }

    private var caseCount: Int { Set(allQuestions.map(\.caseID)).count }

    var body: some View {
        ZStack {
            CaseWisePalette.background.ignoresSafeArea()
            VStack(spacing: 0) {

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 18) {
                        if let errorMessage {
                            ContentUnavailableView("Unable to Load Questions", systemImage: "exclamationmark.triangle", description: Text(errorMessage))
                        } else {
                            HStack(spacing: 0) {
                                modeButton("Random mix", selected: true) {}
                                modeButton("Subject wise", selected: false) { navigateToSubjectSelection = true }
                            }
                            .padding(4)
                            .background(CaseWisePalette.chip, in: Capsule())

                            HStack(spacing: 10) {
                                stat("\(allQuestions.count)", "Questions")
                                stat("\(caseCount)", "Cases")
                                stat(progress.averageQuizScore.map { "\($0)%" } ?? "—", "Your average")
                            }

                            VStack(alignment: .leading, spacing: 10) {
                                Text("Number of questions").font(.subheadline.weight(.semibold))
                                HStack(spacing: 6) {
                                    ForEach(countChoices, id: \.self) { count in
                                        Button { selectedQuestionCount = count } label: {
                                            Text("\(count)")
                                                .font(.subheadline.weight(.semibold))
                                                .foregroundStyle(selectedQuestionCount == count ? Color.white : CaseWisePalette.ink)
                                                .frame(maxWidth: .infinity).frame(height: 40)
                                                .background(selectedQuestionCount == count ? CaseWisePalette.primaryFill : CaseWisePalette.softCard, in: Capsule())
                                        }.buttonStyle(.plain)
                                    }
                                }
                            }
                            .padding(16)
                            .background(CaseWisePalette.softCard, in: RoundedRectangle(cornerRadius: 18))

                            VStack(alignment: .leading, spacing: 10) {
                                Label("How it works", systemImage: "info.circle").font(.subheadline.weight(.semibold))
                                howItWorks("1", "Pick an answer and tap Next. You can go back and change answers.")
                                howItWorks("2", "Use the case hint if you need a reminder of the facts.")
                                howItWorks("3", "Finish to see your score and review every answer with its explanation.")
                            }
                            .padding(16)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(CaseWisePalette.softCard, in: RoundedRectangle(cornerRadius: 18))
                        }
                    }
                    .padding(.horizontal, 20).padding(.top, 4).padding(.bottom, 14)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                Button(action: start) {
                    Label("Start Quiz", systemImage: "play.fill")
                        .font(.callout.weight(.semibold))
                        .foregroundStyle(.white).frame(maxWidth: .infinity).frame(height: 52)
                        .background(allQuestions.isEmpty ? Color.primary.opacity(0.35) : CaseWisePalette.primaryFill, in: Capsule())
                }
                .disabled(allQuestions.isEmpty)
                .padding(.horizontal, 20).padding(.vertical, 12)
            }
        }
        .navigationTitle("Critical Thinking Quiz")
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(isPresented: $navigateToSubjectSelection) { SubjectWiseQuizSelectionView() }
        .fullScreenCover(item: $session) { config in
            QuizSessionView(title: config.title, questions: config.questions, quizID: config.quizID, casesByID: casesByID)
                .environmentObject(progress)
        }
        .task { loadQuestions() }
    }

    private func start() {
        let questions = Array(allQuestions.shuffled().prefix(selectedQuestionCount))
        session = QuizSessionConfig(title: "Critical Thinking", questions: questions, quizID: "criminal-law-critical-thinking")
    }

    private func modeButton(_ title: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title).font(.subheadline.weight(.semibold))
                .foregroundStyle(selected ? Color.white : CaseWisePalette.ink)
                .frame(maxWidth: .infinity).frame(height: 40)
                .background(selected ? CaseWisePalette.primaryFill : Color.clear, in: Capsule())
        }.buttonStyle(.plain)
    }

    private func stat(_ value: String, _ label: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(value).font(.title3.weight(.bold))
            Text(label).font(.caption2.weight(.medium)).foregroundStyle(.secondary)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(CaseWisePalette.softCard, in: RoundedRectangle(cornerRadius: 15))
    }

    private func howItWorks(_ number: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Text(number).font(.caption.weight(.bold)).foregroundStyle(.white)
                .frame(width: 22, height: 22).background(CaseWisePalette.primaryFill, in: Circle())
            Text(text).font(.footnote).foregroundStyle(CaseWisePalette.bodyText)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func loadQuestions() {
        do {
            let bundled = try CaseRepository.loadQuizQuestions()
            allQuestions = CriticalThinkingQuestionPool.studied(bundled, completedCaseIDs: progress.completedCaseIDs)
            casesByID = Dictionary(uniqueKeysWithValues: try CaseRepository.loadCases().map { ($0.id, $0) })
            if allQuestions.isEmpty { errorMessage = "There are no bundled quiz questions yet." }
            if !countChoices.contains(selectedQuestionCount) { selectedQuestionCount = countChoices.first ?? 0 }
        } catch { errorMessage = error.localizedDescription }
    }
}

#Preview {
    NavigationStack { CriticalThinkingQuizView().environmentObject(ProgressStore()) }
}
