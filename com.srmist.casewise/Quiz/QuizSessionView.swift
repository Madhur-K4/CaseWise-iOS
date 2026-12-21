import SwiftUI

/// Runs a quiz one question at a time. Answers are only revealed on the results screen,
/// which reviews every question with the correct answer and explanation.
struct QuizSessionView: View {
    let title: String
    let questions: [QuizQuestion]
    let quizID: String
    var casesByID: [String: LegalCase] = [:]
    var doneTitle = "Done"
    /// Called with the score when the student finishes the last question.
    var onFinished: ((Int) -> Void)? = nil

    @EnvironmentObject private var progress: ProgressStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var answers: [String: Int] = [:]
    @State private var index = 0
    @State private var showResults = false
    @State private var confirmExit = false
    @State private var showHint = false

    /// A short, plain cross-fade between questions; no springs or movement.
    private static let pageFade = Animation.easeInOut(duration: 0.18)

    private var current: QuizQuestion? { questions.indices.contains(index) ? questions[index] : nil }
    private var isLast: Bool { index == questions.count - 1 }
    private var score: Int { questions.filter { answers[$0.id] == $0.correctAnswerIndex }.count }

    var body: some View {
        ZStack {
            QuizPalette.background.ignoresSafeArea()
            if questions.isEmpty {
                ContentUnavailableView("No Questions", systemImage: "questionmark.circle",
                                       description: Text("There are no questions for this selection yet."))
            } else if showResults {
                QuizResultsView(title: title, questions: questions, answers: answers, casesByID: casesByID,
                                doneTitle: doneTitle, onRetake: retake, onDone: { dismiss() })
            } else if let question = current {
                questionScreen(question)
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .toolbar(.hidden, for: .tabBar)
        .onAppear { progress.beginStudySession(category: "Quiz & Practice") }
        .onDisappear { progress.endStudySession() }
        .confirmationDialog("Leave this quiz?", isPresented: $confirmExit, titleVisibility: .visible) {
            Button("Leave Quiz", role: .destructive) { dismiss() }
            Button("Keep Going", role: .cancel) {}
        } message: {
            Text("Your answers so far won't be saved.")
        }
        .sheet(isPresented: $showHint) { hintSheet }
    }

    // MARK: Question

    private func questionScreen(_ question: QuizQuestion) -> some View {
        VStack(spacing: 0) {
            HStack {
                Button {
                    if answers.isEmpty { dismiss() } else { confirmExit = true }
                } label: {
                    Image(systemName: "xmark")
                        .font(.callout.weight(.semibold))
                        .foregroundStyle(QuizPalette.ink)
                        .frame(width: 38, height: 38)
                        .background(Color.primary.opacity(0.05), in: Circle())
                }
                .accessibilityLabel("Close quiz")
                Spacer()
                VStack(spacing: 2) {
                    Text(title).font(.footnote.weight(.semibold)).foregroundStyle(.secondary).lineLimit(1)
                    Text("Question \(index + 1) of \(questions.count)").font(.callout.weight(.bold))
                }
                Spacer()
                Button { progress.toggleQuestionBookmark(for: question.id) } label: {
                    Image(systemName: progress.isQuestionBookmarked(question.id) ? "bookmark.fill" : "bookmark")
                        .font(.callout.weight(.medium))
                        .foregroundStyle(progress.isQuestionBookmarked(question.id) ? QuizPalette.accent : QuizPalette.ink)
                        .frame(width: 38, height: 38)
                }
                .accessibilityLabel(progress.isQuestionBookmarked(question.id) ? "Remove question bookmark" : "Bookmark question")
            }
            .padding(.horizontal, 20).padding(.top, 10).padding(.bottom, 12)

            ProgressView(value: Double(index + 1), total: Double(questions.count))
                .tint(CaseWisePalette.ink)
                .animation(.easeInOut(duration: 0.25), value: index)
                .padding(.horizontal, 20).padding(.bottom, 18)

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    Text((question.topic ?? casesByID[question.caseID]?.displayCategory ?? "Criminal Law").uppercased())
                        .font(.caption2.weight(.bold)).tracking(1.1).foregroundStyle(.secondary)
                    Text(question.question)
                        .font(.title2.weight(.bold))
                        .foregroundStyle(QuizPalette.ink)
                        .lineSpacing(3)
                        .fixedSize(horizontal: false, vertical: true)

                    VStack(spacing: 10) {
                        ForEach(Array(question.options.enumerated()), id: \.offset) { optionIndex, option in
                            optionRow(option, selected: answers[question.id] == optionIndex) {
                                answers[question.id] = optionIndex
                            }
                        }
                    }

                    if question.hint != nil || casesByID[question.caseID] != nil {
                        Button { showHint = true } label: {
                            Label(question.hint != nil ? "Show hint" : "Show case hint", systemImage: "lightbulb")
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(QuizPalette.ink)
                        }
                        .padding(.top, 2)
                    }

                    Text("Answers are revealed when you finish the quiz.")
                        .font(.caption).foregroundStyle(.secondary)
                }
                .padding(.horizontal, 20).padding(.bottom, 24)
                .id(question.id)
                .transition(.opacity)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            HStack(spacing: 12) {
                Button {
                    withAnimation(reduceMotion ? nil : Self.pageFade) { index -= 1 }
                } label: {
                    Label("Previous", systemImage: "chevron.left")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(QuizPalette.ink)
                        .frame(maxWidth: .infinity).frame(height: 52)
                        .background(CaseWisePalette.card, in: Capsule())
                }
                .disabled(index == 0)
                .opacity(index == 0 ? 0.5 : 1)

                Button(action: next) {
                    Text(isLast ? "Finish Quiz" : "Next")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity).frame(height: 52)
                        .background(answers[question.id] == nil ? Color.primary.opacity(0.3) : CaseWisePalette.primaryFill, in: Capsule())
                }
                .disabled(answers[question.id] == nil)
            }
            .padding(.horizontal, 20).padding(.top, 8).padding(.bottom, 12)
        }
    }

    private func optionRow(_ text: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: selected ? "largecircle.fill.circle" : "circle")
                    .font(.title3)
                    .foregroundStyle(selected ? CaseWisePalette.ink : Color.gray)
                OptionText(text: text, selected: selected)
                Spacer(minLength: 0)
            }
            .padding(13)
            .background(selected ? CaseWisePalette.chip : CaseWisePalette.card,
                        in: RoundedRectangle(cornerRadius: 13))
            // strokeBorder draws inside the shape, so a thicker selected border doesn't change the size.
            .overlay(RoundedRectangle(cornerRadius: 13).strokeBorder(selected ? Color.primary.opacity(0.6) : CaseWisePalette.border, lineWidth: selected ? 1.5 : 1))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityIdentifier("quizOption")
    }

    private var hintSheet: some View {
        let legalCase = current.flatMap { casesByID[$0.caseID] }
        return ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 10) {
                Text("Hint").font(.title3.weight(.bold))
                if let hint = current?.hint {
                    Text(hint).font(.subheadline).lineSpacing(3)
                        .fixedSize(horizontal: false, vertical: true)
                } else if let legalCase {
                    Text(legalCase.title).font(.subheadline.weight(.semibold)).foregroundStyle(.secondary)
                    Text(legalCase.summary ?? legalCase.facts).font(.subheadline).lineSpacing(3)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(24).padding(.top, 12)
        }
        .presentationDetents([.medium])
        .presentationBackground(QuizPalette.background)
    }

    // MARK: Flow

    private func next() {
        guard let question = current, answers[question.id] != nil else { return }
        if isLast {
            progress.recordQuizAttempt(quizID: quizID, correctAnswers: score, totalQuestions: questions.count)
            onFinished?(score)
            withAnimation(reduceMotion ? nil : Self.pageFade) { showResults = true }
        } else {
            withAnimation(reduceMotion ? nil : Self.pageFade) { index += 1 }
        }
    }

    private func retake() {
        answers = [:]
        index = 0
        withAnimation(reduceMotion ? nil : Self.pageFade) { showResults = false }
    }
}

/// Score and a question-by-question review shown at the end of a quiz.
struct QuizResultsView: View {
    let title: String
    let questions: [QuizQuestion]
    let answers: [String: Int]
    let casesByID: [String: LegalCase]
    let doneTitle: String
    let onRetake: () -> Void
    let onDone: () -> Void

    private var score: Int { questions.filter { answers[$0.id] == $0.correctAnswerIndex }.count }
    private var fraction: Double { questions.isEmpty ? 0 : Double(score) / Double(questions.count) }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    VStack(spacing: 10) {
                        ZStack {
                            Circle().stroke(Color.primary.opacity(0.08), lineWidth: 10)
                            Circle().trim(from: 0, to: fraction)
                                .stroke(QuizPalette.success, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                                .rotationEffect(.degrees(-90))
                            VStack(spacing: 0) {
                                Text("\(Int((fraction * 100).rounded()))%").font(.title.weight(.bold))
                                Text("score").font(.caption2).foregroundStyle(.secondary)
                            }
                        }
                        .frame(width: 112, height: 112)
                        Text("Quiz Complete").font(.title.weight(.bold))
                        Text("\(score) of \(questions.count) correct · \(title)")
                            .font(.subheadline.weight(.medium)).foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                        Text("Your result has been saved on this device.")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 24)

                    Text("Review your answers").font(.headline.weight(.bold)).padding(.top, 6)

                    ForEach(Array(questions.enumerated()), id: \.element.id) { number, question in
                        reviewCard(number: number + 1, question: question)
                    }
                }
                .padding(.horizontal, 20).padding(.bottom, 20)
            }

            HStack(spacing: 12) {
                Button(action: onRetake) {
                    Label("Retake", systemImage: "arrow.counterclockwise")
                        .font(.subheadline.weight(.semibold)).foregroundStyle(QuizPalette.ink)
                        .frame(maxWidth: .infinity).frame(height: 52)
                        .background(CaseWisePalette.card, in: Capsule())
                }
                Button(action: onDone) {
                    Text(doneTitle)
                        .font(.subheadline.weight(.semibold)).foregroundStyle(.white)
                        .frame(maxWidth: .infinity).frame(height: 52)
                        .background(CaseWisePalette.primaryFill, in: Capsule())
                }
            }
            .padding(.horizontal, 20).padding(.top, 8).padding(.bottom, 12)
        }
    }

    private func reviewCard(number: Int, question: QuizQuestion) -> some View {
        let chosen = answers[question.id]
        let correct = chosen == question.correctAnswerIndex
        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: correct ? "checkmark.circle.fill" : "xmark.circle.fill")
                    .foregroundStyle(correct ? QuizPalette.success : Color.red)
                Text("Question \(number)").font(.caption.weight(.bold)).foregroundStyle(.secondary)
                Spacer()
                if let legalCase = casesByID[question.caseID] {
                    Text(legalCase.title).font(.caption2).foregroundStyle(.secondary).lineLimit(1)
                }
            }
            Text(question.question).font(.subheadline.weight(.semibold)).fixedSize(horizontal: false, vertical: true)

            if let chosen, question.options.indices.contains(chosen) {
                answerLine(label: "Your answer", text: question.options[chosen], color: correct ? QuizPalette.success : .red)
            }
            if !correct, question.options.indices.contains(question.correctAnswerIndex) {
                answerLine(label: "Correct answer", text: question.options[question.correctAnswerIndex], color: QuizPalette.success)
            }
            Text(question.explanation)
                .font(.footnote).lineSpacing(3).foregroundStyle(CaseWisePalette.bodyText)
                .fixedSize(horizontal: false, vertical: true)
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(CaseWisePalette.chip, in: RoundedRectangle(cornerRadius: 12))

            if let citation = question.citation {
                Label(citation, systemImage: "quote.opening")
                    .font(.caption).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(15)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(CaseWisePalette.card, in: RoundedRectangle(cornerRadius: 16))
    }

    private func answerLine(label: String, text: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label.uppercased()).font(.caption2.weight(.bold)).tracking(0.8).foregroundStyle(color)
            Text(text).font(.subheadline.weight(.medium)).fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// Option text that looks bolder when selected without rewrapping.
///
/// A heavier font weight has wider letters, so long options would move words onto the next
/// line. Instead the same text is drawn again a fraction of a point to the side, which
/// thickens the strokes while the layout, and so every line break, stays identical.
private struct OptionText: View {
    let text: String
    let selected: Bool

    private var color: Color {
        selected ? CaseWisePalette.ink : Color.primary.opacity(0.75)
    }

    var body: some View {
        Text(text)
            .font(.subheadline.weight(.medium))
            .foregroundStyle(color)
            .multilineTextAlignment(.leading)
            .overlay(alignment: .topLeading) {
                if selected {
                    Text(text)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(color)
                        .multilineTextAlignment(.leading)
                        .offset(x: 0.45)
                        .accessibilityHidden(true)
                }
            }
    }
}

enum QuizPalette {
    static let background = CaseWisePalette.background
    static let ink = CaseWisePalette.ink
    static let accent = CaseWisePalette.accent
    static let success = Color(red: 0.15, green: 0.65, blue: 0.55)
}

/// A quiz ready to present, used with `.fullScreenCover(item:)`.
struct QuizSessionConfig: Identifiable {
    let id = UUID()
    let title: String
    let questions: [QuizQuestion]
    let quizID: String
}
