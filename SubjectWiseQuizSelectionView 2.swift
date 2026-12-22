import SwiftUI

private struct QuizTopicGroup: Identifiable {
    let caseID: String
    let category: String
    let title: String
    let year: Int
    let topics: [String]
    let subjects: [LegalSubject]
    let questions: [QuizQuestion]
    var id: String { caseID }

    func matches(_ query: String) -> Bool {
        category.localizedCaseInsensitiveContains(query) || title.localizedCaseInsensitiveContains(query)
            || topics.contains { $0.localizedCaseInsensitiveContains(query) }
            || subjects.contains { $0.rawValue == query }
    }
}

struct SubjectWiseQuizSelectionView: View {
    @EnvironmentObject private var progress: ProgressStore
    @Environment(GeneratedQuizStore.self) private var quizStore
    @Environment(\.dismiss) private var dismiss
    @State private var questions: [QuizQuestion] = []
    @State private var cases: [LegalCase] = []
    @State private var selectedCaseID: String?
    @State private var questionCount = 1
    @State private var navigateToQuiz = false
    @State private var errorMessage: String?
    @State private var subjectFilter: LegalSubject?
    @State private var difficulty: String?

    var initialTopic: String? = nil

    private var topicGroups: [QuizTopicGroup] {
        Dictionary(grouping: questions, by: \.caseID).compactMap { caseID, items in
            guard let legalCase = cases.first(where: { $0.id == caseID }) else { return nil }
            var topics: [String] = []
            for topic in items.compactMap(\.topic) where !topics.contains(topic) { topics.append(topic) }
            return QuizTopicGroup(
                caseID: caseID,
                category: legalCase.displayCategory,
                title: legalCase.title,
                year: legalCase.year,
                topics: topics,
                subjects: legalCase.subjects,
                questions: items.filter { difficulty == nil || $0.difficulty == difficulty }
            )
        }
        .filter { group in initialTopic.map(group.matches) ?? true }
        .filter { group in subjectFilter.map(group.subjects.contains) ?? true }
        .filter { !$0.questions.isEmpty }
        .sorted { $0.year == $1.year ? $0.title < $1.title : $0.year > $1.year }
    }

    /// Subjects that have at least one question, in the standard order.
    private var availableSubjects: [LegalSubject] {
        let caseIDs = Set(questions.map(\.caseID))
        let present = Set(cases.filter { caseIDs.contains($0.id) }.flatMap(\.subjects))
        return LegalSubject.allCases.filter(present.contains)
    }

    private var difficulties: [String] {
        ["Easy", "Medium", "Hard"].filter { level in questions.contains { $0.difficulty == level } }
    }

    private var selectedGroup: QuizTopicGroup? { topicGroups.first { $0.caseID == selectedCaseID } }
    private var questionIDs: [String] { Array((selectedGroup?.questions ?? []).prefix(questionCount)).map(\.id) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Choose a subject, then a case to practise. Answers are revealed at the end.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                subjectChips

                if let errorMessage {
                    ContentUnavailableView("Unable to Load Quiz Topics", systemImage: "exclamationmark.triangle", description: Text(errorMessage))
                } else if topicGroups.isEmpty {
                    ContentUnavailableView("No Questions Here", systemImage: "questionmark.circle",
                                           description: Text("No generated questions match this subject and difficulty yet. Open a case study to generate its questions, or try another filter."))
                } else {
                    Text("\(topicGroups.count) case\(topicGroups.count == 1 ? "" : "s") · \(topicGroups.map(\.questions.count).reduce(0, +)) questions")
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(.secondary)
                    ForEach(topicGroups) { group in
                        groupRow(group)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 24)
        }
        .scrollIndicators(.hidden)
        .background(CaseWisePalette.background)
        .safeAreaInset(edge: .bottom) { startBar }
        .navigationTitle("Subject Quiz")
        .toolbarTitleDisplayMode(.inlineLarge)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) { difficultyMenu }
        }
        .task { loadContent() }
        .onChange(of: subjectFilter) { _, _ in keepSelectionVisible() }
        .onChange(of: difficulty) { _, _ in keepSelectionVisible() }
        .navigationDestination(isPresented: $navigateToQuiz) {
            QuizQuestionsView(questionIDs: questionIDs, title: selectedGroup?.title)
        }
    }

    private var subjectChips: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                chip("All Subjects", symbol: "square.grid.2x2", isSelected: subjectFilter == nil) { subjectFilter = nil }
                ForEach(availableSubjects) { subject in
                    chip(subject.rawValue, symbol: subject.symbol, isSelected: subjectFilter == subject) { subjectFilter = subject }
                }
            }
        }
        .scrollIndicators(.hidden)
        .contentMargins(.horizontal, 16, for: .scrollContent)
        .padding(.horizontal, -16)
    }

    private func chip(_ title: String, symbol: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: { withAnimation(.snappy(duration: 0.2)) { action() } }) {
            Label(title, systemImage: symbol)
                .font(.subheadline.weight(isSelected ? .semibold : .regular))
                .foregroundStyle(isSelected ? Color.white : CaseWisePalette.ink)
                .padding(.horizontal, 16)
                .frame(minHeight: 36)
                .background(isSelected ? CaseWisePalette.primaryFill : CaseWisePalette.chip, in: .capsule)
                .padding(.vertical, 4) // 44 pt touch target around a 36 pt chip
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var difficultyMenu: some View {
        Menu {
            Picker("Difficulty", selection: $difficulty) {
                Text("Any Difficulty").tag(String?.none)
                ForEach(difficulties, id: \.self) { Text($0).tag(Optional($0)) }
            }
        } label: {
            Label("Difficulty", systemImage: difficulty == nil
                  ? "line.3.horizontal.decrease.circle" : "line.3.horizontal.decrease.circle.fill")
        }
        .accessibilityValue(difficulty ?? "Any")
    }

    private func groupRow(_ group: QuizTopicGroup) -> some View {
        let isSelected = selectedCaseID == group.caseID
        return Button {
            selectedCaseID = group.caseID
            questionCount = max(1, group.questions.count)
        } label: {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                        .font(.title3)
                        .foregroundStyle(isSelected ? CaseWisePalette.accent : Color.secondary)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(group.subjects.map(\.rawValue).joined(separator: " · "))
                            .font(.caption.weight(.bold)).foregroundStyle(.secondary)
                            .lineLimit(1)
                        Text(group.title).font(.headline).foregroundStyle(.primary).multilineTextAlignment(.leading)
                        if !group.topics.isEmpty {
                            Text(group.topics.prefix(3).joined(separator: " · "))
                                .font(.footnote).foregroundStyle(.secondary)
                                .multilineTextAlignment(.leading)
                        }
                        Text("\(String(group.year)) · \(group.questions.count) question\(group.questions.count == 1 ? "" : "s")")
                            .font(.footnote).foregroundStyle(.secondary)
                    }
                    Spacer(minLength: 0)
                }
                if isSelected && group.questions.count > 1 {
                    Divider()
                    Stepper("Questions per session: \(questionCount)", value: $questionCount, in: 1...group.questions.count)
                        .font(.subheadline.weight(.medium))
                }
            }
            .padding(16)
            .background(CaseWisePalette.card, in: .rect(cornerRadius: 20, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(isSelected ? CaseWisePalette.accent.opacity(0.6) : Color.clear, lineWidth: 1.5))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var startBar: some View {
        Button { navigateToQuiz = true } label: {
            Text(selectedGroup == nil ? "Select a Case" : "Start Quiz · \(questionCount) Question\(questionCount == 1 ? "" : "s")")
                .font(.headline)
                .frame(maxWidth: .infinity)
                .frame(minHeight: 50)
        }
        .buttonStyle(.glassProminent)
        .tint(CaseWisePalette.primaryFill)
        .disabled(selectedGroup == nil)
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
    }

    /// Clears the selection when a filter hides the selected case.
    private func keepSelectionVisible() {
        if let selectedCaseID, !topicGroups.contains(where: { $0.caseID == selectedCaseID }) {
            self.selectedCaseID = nil
        }
        if let selectedGroup { questionCount = min(questionCount, max(1, selectedGroup.questions.count)) }
    }

    private func loadContent() {
        questions = CriticalThinkingQuestionPool.studied(quizStore.allQuestions, completedCaseIDs: progress.completedCaseIDs)
        do {
            cases = try CaseRepository.loadCases()
        } catch {
            errorMessage = error.localizedDescription
            return
        }
        if initialTopic != nil, let first = topicGroups.first {
            selectedCaseID = first.caseID
            questionCount = max(1, first.questions.count)
        }
    }
}

#Preview {
    NavigationStack {
        SubjectWiseQuizSelectionView()
            .environmentObject(ProgressStore())
            .environment(GeneratedQuizStore())
    }
}
