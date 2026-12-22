import SwiftUI

/// Sets up a mixed critical-thinking quiz, then runs it one question at a time with
/// answers revealed at the end.
private enum CriticalThinkingMode { case random, ipcToBNS }

struct CriticalThinkingQuizView: View {
    @EnvironmentObject private var progress: ProgressStore
    @Environment(GeneratedQuizStore.self) private var quizStore
    @Environment(\.dismiss) private var dismiss
    @State private var allQuestions: [QuizQuestion] = []
    @State private var casesByID: [String: LegalCase] = [:]
    @State private var errorMessage: String?
    @State private var selectedQuestionCount = 10
    @State private var session: QuizSessionConfig?
    @State private var navigateToSubjectSelection = false
    @State private var mode: CriticalThinkingMode = .random
    @State private var isGeneratingIPCBNS = false
    @State private var ipcBNSError: String?
    var statuteComparisonGenerator: any StatuteComparisonQuestionGenerating = AIStatuteComparisonQuestionGenerator()

    private var countChoices: [Int] {
        let choices = [5, 10, 15, 20].filter { $0 <= allQuestions.count }
        return choices.isEmpty ? [allQuestions.count] : choices
    }

    private var caseCount: Int { Set(allQuestions.map(\.caseID)).count }

    private var startDisabled: Bool { mode == .ipcToBNS ? ipcBNSCandidateCases.isEmpty : allQuestions.isEmpty }

    /// Cases citing a statute from the IPC/BNS transition, preferring ones already studied;
    /// falls back to the whole catalogue before anything has been studied.
    private var ipcBNSCandidateCases: [LegalCase] {
        let withEra = casesByID.values.filter { ($0.relevantStatutes ?? []).contains { StatuteReference($0).era != nil } }
        let studied = withEra.filter { progress.completedCaseIDs.contains($0.id) }
        return Array(studied.isEmpty ? withEra : studied)
    }

    var body: some View {
        ZStack {
            CaseWisePalette.background.ignoresSafeArea()
            VStack(spacing: 0) {

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 16) {
                        if let errorMessage {
                            ContentUnavailableView("Unable to Load Questions", systemImage: "exclamationmark.triangle", description: Text(errorMessage))
                        } else {
                            HStack(spacing: 0) {
                                modeButton("Random mix", selected: mode == .random) { mode = .random }
                                modeButton("IPC → BNS", selected: mode == .ipcToBNS) { mode = .ipcToBNS }
                            }
                            .padding(4)
                            .background(CaseWisePalette.chip, in: Capsule())

                            if mode == .ipcToBNS {
                                VStack(alignment: .leading, spacing: 8) {
                                    Text("Generates AI questions on the transition from IPC/CrPC/Evidence Act to "
                                         + "BNS/BNSS/BSA, anchored on cases you've studied.")
                                        .font(.footnote).foregroundStyle(.secondary)
                                    stat("\(ipcBNSCandidateCases.count)", "Eligible cases")
                                    if let ipcBNSError {
                                        Text(ipcBNSError).font(.caption2).foregroundStyle(.secondary)
                                    }
                                }
                                .padding(16)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(CaseWisePalette.softCard, in: RoundedRectangle(cornerRadius: 20))
                            } else if allQuestions.isEmpty {
                                Text("Open a case study to generate its questions first — Critical Thinking draws on cases you've already practised.")
                                    .font(.footnote).foregroundStyle(.secondary)
                                    .padding(16)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .background(CaseWisePalette.softCard, in: RoundedRectangle(cornerRadius: 20))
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
                            }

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

                Button {
                    if mode == .ipcToBNS { Task { await startIPCBNS() } } else { start() }
                } label: {
                    if isGeneratingIPCBNS {
                        ProgressView().tint(.white).frame(maxWidth: .infinity).frame(minHeight: 50)
                    } else {
                        Label("Start Quiz", systemImage: "play.fill")
                            .font(.headline)
                            .foregroundStyle(.white).frame(maxWidth: .infinity).frame(minHeight: 50)
                            .background(startDisabled ? Color.primary.opacity(0.35) : CaseWisePalette.primaryFill, in: Capsule())
                    }
                }
                .disabled(startDisabled || isGeneratingIPCBNS)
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

    /// Generates a handful of IPC/BNS transition questions across a few eligible cases.
    /// Each case's own generator call is independent, so one case failing doesn't block the rest.
    private func startIPCBNS() async {
        isGeneratingIPCBNS = true
        ipcBNSError = nil
        defer { isGeneratingIPCBNS = false }
        let candidates = Array(ipcBNSCandidateCases.shuffled().prefix(3))
        guard !candidates.isEmpty else {
            ipcBNSError = "No studied case cites a statute from the IPC/BNS transition yet."
            return
        }
        var generated: [QuizQuestion] = []
        var lastError: String?
        for legalCase in candidates {
            do {
                generated += try await statuteComparisonGenerator.generateQuestions(for: legalCase, count: 2)
            } catch {
                lastError = error.localizedDescription
            }
        }
        guard !generated.isEmpty else {
            ipcBNSError = lastError ?? "Couldn't generate any IPC/BNS questions."
            return
        }
        session = QuizSessionConfig(title: "IPC \u{2192} BNS", questions: generated, quizID: "ipc-bns-critical-thinking")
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
        allQuestions = CriticalThinkingQuestionPool.studied(quizStore.allQuestions, completedCaseIDs: progress.completedCaseIDs)
        do {
            casesByID = Dictionary(uniqueKeysWithValues: try CaseRepository.loadCases().map { ($0.id, $0) })
        } catch {
            errorMessage = error.localizedDescription
            return
        }
        if !countChoices.contains(selectedQuestionCount) { selectedQuestionCount = countChoices.first ?? 0 }
    }
}

#Preview {
    NavigationStack {
        CriticalThinkingQuizView()
            .environmentObject(ProgressStore())
            .environment(GeneratedQuizStore())
    }
}
