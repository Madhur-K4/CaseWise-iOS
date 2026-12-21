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
                    VStack(alignment: .leading, spacing: 16) {
                        if let errorMessage {
                            ContentUnavailableView("Unable to Load Questions", systemImage: "exclamationmark.triangle", description: Text(errorMessage))
                        } else {
                            AdaptiveRow(spacing: 12) {
                                stat("\(allQuestions.count)", "Questions")
                                stat("\(caseCount)", "Cases")
                                stat(progress.averageQuizScore.map { "\($0)%" } ?? "—", "Your average")
                            }

                            VStack(alignment: .leading, spacing: 12) {
                                Text("Number of questions").font(.subheadline.weight(.semibold))
                                Picker("Number of questions", selection: $selectedQuestionCount) {
                                    ForEach(countChoices, id: \.self) { Text("\($0)").tag($0) }
                                }
                                .pickerStyle(.segmented)
                                .controlSize(.large)
                            }
                            .padding(16)
                            .background(CaseWisePalette.softCard, in: RoundedRectangle(cornerRadius: 20))

                            Button { navigateToSubjectSelection = true } label: {
                                HStack(spacing: 12) {
                                    Image(systemName: "books.vertical.fill")
                                        .foregroundStyle(CaseWisePalette.accent)
                                    Text("Subject wise").font(.body).foregroundStyle(CaseWisePalette.ink)
                                    Spacer()
                                    Image(systemName: "chevron.right")
                                        .font(.footnote.weight(.semibold)).foregroundStyle(.tertiary)
                                }
                                .padding(.horizontal, 16)
                                .frame(minHeight: 50)
                                .background(CaseWisePalette.softCard, in: RoundedRectangle(cornerRadius: 20))
                                .contentShape(.rect)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("Subject wise")
                            .accessibilityHint("Practise questions on one case or subject")

                            VStack(alignment: .leading, spacing: 12) {
                                Label("How it works", systemImage: "info.circle").font(.subheadline.weight(.semibold))
                                howItWorks("1", "Pick an answer and tap Next. You can go back and change answers.")
                                howItWorks("2", "Use the case hint if you need a reminder of the facts.")
                                howItWorks("3", "Finish to see your score and review every answer with its explanation.")
                            }
                            .padding(16)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(CaseWisePalette.softCard, in: RoundedRectangle(cornerRadius: 20))
                        }
                    }
                    .padding(.horizontal, 16).padding(.top, 4).padding(.bottom, 16)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                Button(action: start) {
                    Label("Start Quiz", systemImage: "play.fill")
                        .font(.headline)
                        .foregroundStyle(.white).frame(maxWidth: .infinity).frame(minHeight: 50)
                        .background(allQuestions.isEmpty ? Color.primary.opacity(0.35) : CaseWisePalette.primaryFill, in: Capsule())
                }
                .disabled(allQuestions.isEmpty)
                .padding(.horizontal, 16).padding(.vertical, 12)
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

    private func stat(_ value: String, _ label: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(value).font(.title3.weight(.bold)).foregroundStyle(CaseWisePalette.accent)
            Text(label).font(.caption.weight(.medium)).foregroundStyle(.secondary)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(CaseWisePalette.softCard, in: RoundedRectangle(cornerRadius: 20))
    }

    private func howItWorks(_ number: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text(number).font(.caption.weight(.bold)).foregroundStyle(.white)
                .scaledFrame(width: 22, height: 22).background(CaseWisePalette.tileTerracotta, in: Circle())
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
