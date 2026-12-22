import SwiftUI

struct CaseStudyView: View {
    @EnvironmentObject private var progress: ProgressStore
    @Environment(GeneratedQuizStore.self) private var quizStore
    @Environment(\.dismiss) private var dismiss
    @State private var questions: [QuizQuestion] = []
    @State private var quizSession: QuizSessionConfig?
    @State private var askForQuiz = false
    @State private var hasPromptedForQuiz = false
    @State private var quizFinished = false
    @State private var reachedEnd = false
    @State private var questionGenerationError: String?
    let legalCase: LegalCase
    /// Part of today's study plan: the case study leads straight into its quiz.
    var guidedPlan = false

    private var isGeneratingQuestions: Bool { quizStore.isGenerating(legalCase.id) }

    var body: some View {
        ZStack {
            CaseWisePalette.background.ignoresSafeArea()
            VStack(spacing: 0) {
                HStack {
                    Button { dismiss() } label: {
                        Image(systemName: "chevron.left").font(.body.weight(.medium))
                            .foregroundStyle(CaseWisePalette.accent)
                            .frame(width: 38, height: 38).background(Color.primary.opacity(0.04), in: Circle())
                    }
                    Spacer()
                    Text("Case Study").font(.headline.weight(.bold))
                    Spacer()
                    Button { progress.toggleBookmark(for: legalCase.id) } label: {
                        Image(systemName: progress.isBookmarked(legalCase.id) ? "bookmark.fill" : "bookmark")
                            .foregroundStyle(progress.isBookmarked(legalCase.id) ? Color.blue : Color.primary)
                    }
                }.padding(.horizontal, 20).padding(.top, 8).padding(.bottom, 10)

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 20) {
                        CaseHeader(legalCase: legalCase)
                        Text(legalCase.summary ?? legalCase.facts)
                            .font(.body).lineLimit(5).textSelection(.enabled)
                            .padding(16).frame(maxWidth: .infinity, alignment: .leading)
                            .background(CaseWisePalette.card, in: .rect(cornerRadius: 20, style: .continuous))

                        CaseAnalysisView(legalCase: legalCase)

                        CaseSourceReferencesCard(legalCase: legalCase)

                        endOfStudyCard
                    }.padding(.horizontal, 20).padding(.bottom, 20)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                bottomBar
                    .padding(.horizontal, 20).padding(.vertical, 10)
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .task {
            await loadQuestions()
            promptForQuizIfNeeded()
        }
        .alert("Ready for the quiz?", isPresented: $askForQuiz) {
            Button("Start Quiz") { startQuiz() }
            Button("Not Now", role: .cancel) {}
        } message: {
            Text("You've reached the end of this case study. Test yourself with \(questions.count) question\(questions.count == 1 ? "" : "s") on it now.")
        }
        .fullScreenCover(item: $quizSession) { config in
            QuizSessionView(title: config.title, questions: config.questions, quizID: config.quizID,
                            casesByID: [legalCase.id: legalCase],
                            doneTitle: guidedPlan ? "Finish Plan" : "Done",
                            onFinished: { _ in quizFinished = true })
                .environmentObject(progress)
        }
        .onAppear { progress.beginStudySession(category: "Case Analysis & Summaries") }
        .onDisappear { progress.endStudySession() }
    }
}

extension CaseStudyView {
    /// Shown after the last section: marks the end of reading and offers the quiz.
    @ViewBuilder var endOfStudyCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(quizFinished ? "Case study and quiz complete" : "End of case study",
                  systemImage: quizFinished ? "checkmark.seal.fill" : "flag.checkered")
                .font(.subheadline.weight(.bold))
                .foregroundStyle(quizFinished ? Color(red: 0.15, green: 0.65, blue: 0.55) : CaseWisePalette.ink)
            Text(questions.isEmpty
                 ? (isGeneratingQuestions ? "Preparing a quiz for this case…"
                    : "You've finished reading this case. Mark it as read to track your progress.")
                 : (quizFinished ? "Your quiz result has been saved. You can retake it any time."
                                 : "Test what you've learned with \(questions.count) question\(questions.count == 1 ? "" : "s") on this case."))
                .font(.footnote).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            if !questions.isEmpty {
                Button { finishReading(askFirst: false) } label: {
                    Label(quizFinished ? "Retake Quiz" : "Take the Quiz", systemImage: "questionmark.circle")
                        .font(.subheadline.weight(.semibold)).foregroundStyle(.white)
                        .padding(.horizontal, 16).frame(height: 40)
                        .background(CaseWisePalette.primaryFill, in: Capsule())
                }
            }
            Button { Task { await generateMoreQuestions() } } label: {
                if isGeneratingQuestions {
                    ProgressView().controlSize(.small)
                } else {
                    Label("Generate more questions with AI", systemImage: "sparkles")
                }
            }
            .font(.footnote.weight(.semibold))
            .buttonStyle(.bordered)
            .disabled(isGeneratingQuestions)
            if let questionGenerationError {
                Text(questionGenerationError).font(.caption2).foregroundStyle(.secondary)
            }
        }
        .padding(15)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(CaseWisePalette.chip, in: RoundedRectangle(cornerRadius: 15))
        .onAppear {
            reachedEnd = true
            promptForQuizIfNeeded()
        }
    }

    @ViewBuilder var bottomBar: some View {
        if guidedPlan && quizFinished {
            Button { dismiss() } label: {
                Label("Today's plan complete · Back to plan", systemImage: "checkmark")
                    .font(.subheadline.weight(.semibold)).foregroundStyle(.white)
                    .frame(maxWidth: .infinity).frame(height: 48)
                    .background(Color(red: 0.15, green: 0.65, blue: 0.55), in: Capsule())
            }
        } else {
            Button { finishReading(askFirst: true) } label: {
                Text(questions.isEmpty ? (progress.isCompleted(legalCase.id) ? "Marked as Read" : "Mark as Read") : "Finish Case Study")
                    .font(.subheadline.weight(.semibold)).foregroundStyle(.white)
                    .frame(maxWidth: .infinity).frame(height: 48).background(CaseWisePalette.primaryFill, in: Capsule())
            }
        }
    }

    /// In the guided plan, reaching the end of the case study asks for the quiz once,
    /// as soon as both the end has been reached and the questions have loaded.
    func promptForQuizIfNeeded() {
        guard guidedPlan, reachedEnd, !questions.isEmpty, !hasPromptedForQuiz, !quizFinished else { return }
        hasPromptedForQuiz = true
        progress.markCaseCompleted(legalCase.id)
        askForQuiz = true
    }

    func finishReading(askFirst: Bool) {
        progress.markCaseCompleted(legalCase.id)
        guard !questions.isEmpty else { if guidedPlan { quizFinished = true }; return }
        hasPromptedForQuiz = true
        if askFirst { askForQuiz = true } else { startQuiz() }
    }

    func startQuiz() {
        quizSession = QuizSessionConfig(title: legalCase.title, questions: questions, quizID: "case-\(legalCase.id)")
    }

    func loadQuestions() async {
        questionGenerationError = nil
        do {
            questions = try await quizStore.ensureQuestions(for: legalCase)
        } catch {
            questions = []
            questionGenerationError = error.localizedDescription
        }
    }

    func generateMoreQuestions() async {
        questionGenerationError = nil
        do {
            questions = try await quizStore.generateMore(for: legalCase)
        } catch {
            questionGenerationError = error.localizedDescription
        }
    }
}

#Preview {
    NavigationStack {
        CaseStudyView(legalCase: try! CaseRepository.loadCases().first!)
            .environmentObject(ProgressStore())
            .environment(GeneratedQuizStore())
    }
}
