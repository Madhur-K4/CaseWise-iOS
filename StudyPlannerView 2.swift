import SwiftUI

struct StudyPlannerView: View {
    @EnvironmentObject private var progress: ProgressStore
    @Environment(GeneratedQuizStore.self) private var quizStore
    @Environment(\.dismiss) private var dismiss
    @AppStorage("casewise.plan.weeklyGoalDays") private var weeklyGoal = 5
    @AppStorage("casewise.plan.day") private var planDay = ""
    @AppStorage("casewise.plan.caseID") private var planCaseID = ""
    @State private var cases: [LegalCase] = []
    @State private var errorMessage: String?
    @State private var planQuestionsError: String?
    @State private var openPlanCase = false
    @State private var quizSession: QuizSessionConfig?
    @State private var showCriticalQuiz = false
    @State private var reviseSubject: LegalSubject?

    private var completedCount: Int { cases.filter { progress.isCompleted($0.id) }.count }
    private var unreadCases: [LegalCase] { cases.filter { !progress.isCompleted($0.id) } }
    private var categories: [String] { Array(Set(cases.map(\.displayCategory))).sorted() }
    private var activeDays: Int { progress.activeDaysThisWeek() }
    private var goalFraction: Double { min(1, Double(activeDays) / Double(max(weeklyGoal, 1))) }

    /// Today's case: chosen once per day so the plan doesn't change after you finish it.
    private var planCase: LegalCase? { cases.first { $0.id == planCaseID } }
    private var planQuestions: [QuizQuestion] { quizStore.questions(for: planCaseID) }
    private var isGeneratingPlanQuiz: Bool { quizStore.isGenerating(planCaseID) }
    private var caseStepDone: Bool { planCase.map { progress.isCompleted($0.id) } ?? false }
    private var quizStepDone: Bool { progress.completedQuizToday("case-\(planCaseID)") }
    /// Complete once the quiz is done, or — if generating one for this case failed outright —
    /// once the case itself is read, the same way a case with no bundled quiz used to close out.
    private var planComplete: Bool {
        caseStepDone && (quizStepDone || (planQuestions.isEmpty && planQuestionsError != nil))
    }

    /// The weak-subject-revision and critical-thinking steps of the AI-powered daily plan.
    /// The case + quiz steps above stay on their own tracked flow; these two are additive.
    private var extraPlanTasks: [StudyTask] {
        DailyStudyPlanGenerator.plan(cases: cases, completedCaseIDs: progress.completedCaseIDs, quizAttempts: progress.quizAttempts)
            .tasks
            .filter {
                switch $0.kind {
                case .reviseWeakSubject, .criticalThinkingAssessment: true
                case .readCase, .readSummaries, .casePractice: false
                }
            }
    }

    var body: some View {
        ZStack {
            CaseWisePalette.background.ignoresSafeArea()
            VStack(spacing: 0) {

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Your Study Plan")
                            .font(.title.weight(.bold))
                            .foregroundStyle(CaseWisePalette.ink)

                        weeklyGoalCard

                        AdaptiveRow(spacing: 8) {
                            MetricCard(number: "\(completedCount)", label: "Cases read")
                            MetricCard(number: "\(cases.count)", label: "Case studies")
                            MetricCard(number: "\(progress.quizAttempts.count)", label: "Quiz sessions")
                        }

                        todaysPlan

                        if !unreadCases.isEmpty {
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Up next").font(.callout.weight(.bold))
                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 8) {
                                        ForEach(unreadCases.filter { $0.id != planCaseID }.prefix(5)) { item in
                                            NavigationLink { CaseStudyView(legalCase: item) } label: {
                                                Text(item.title).font(.caption.weight(.medium)).lineLimit(1)
                                                    .foregroundStyle(CaseWisePalette.warmChipText)
                                                    .padding(.horizontal, 12).padding(.vertical, 8)
                                                    .frame(maxWidth: 220)
                                                    .background(CaseWisePalette.warmChipFill, in: Capsule())
                                            }.buttonStyle(.plain)
                                        }
                                    }
                                }
                            }
                        }

                        if !categories.isEmpty {
                            VStack(alignment: .leading, spacing: 12) {
                                Text("Your subjects").font(.callout.weight(.bold))
                                HStack(spacing: 8) {
                                    ForEach(categories, id: \.self) { category in
                                        Text(category).font(.caption.weight(.medium))
                                            .foregroundStyle(CaseWisePalette.greenChipText)
                                            .padding(.horizontal, 12).padding(.vertical, 8)
                                            .background(CaseWisePalette.greenChipFill, in: Capsule())
                                    }
                                }
                            }
                        }

                        if let errorMessage {
                            Text(errorMessage).font(.footnote).foregroundStyle(.secondary)
                        }
                    }.padding(.horizontal, 16).padding(.bottom, 24)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                primaryButton
                    .padding(.horizontal, 16).padding(.vertical, 12)
            }
        }
        .navigationTitle("Study Plan")
        .navigationBarTitleDisplayMode(.inline)
        .task { load() }
        .task(id: planCaseID) { await loadPlanQuestions() }
        .navigationDestination(isPresented: $openPlanCase) {
            if let planCase { CaseStudyView(legalCase: planCase, guidedPlan: true) }
        }
        .navigationDestination(isPresented: $showCriticalQuiz) { CriticalThinkingQuizView() }
        .navigationDestination(item: $reviseSubject) { subject in
            SubjectWiseQuizSelectionView(initialTopic: subject.rawValue)
        }
        .fullScreenCover(item: $quizSession) { config in
            QuizSessionView(title: config.title, questions: config.questions, quizID: config.quizID,
                            casesByID: planCase.map { [$0.id: $0] } ?? [:], doneTitle: "Finish Plan")
                .environmentObject(progress)
        }
    }

    // MARK: Weekly goal

    private var weeklyGoalCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Weekly learning goal").font(.subheadline.weight(.bold))
                    Text(activeDays >= weeklyGoal
                         ? "Goal reached this week. Keep it going!"
                         : "\(activeDays) of \(weeklyGoal) active days this week")
                        .font(.caption).foregroundStyle(.secondary)
                    Menu {
                        Picker("Days per week", selection: $weeklyGoal) {
                            ForEach(1...7, id: \.self) { Text("\($0) day\($0 == 1 ? "" : "s") a week").tag($0) }
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Text("Goal: \(weeklyGoal) day\(weeklyGoal == 1 ? "" : "s") a week")
                            Image(systemName: "chevron.up.chevron.down").font(.caption.weight(.semibold))
                        }
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(CaseWisePalette.accent)
                    }
                    .padding(.top, 2)
                }
                Spacer()
                ZStack {
                    Circle().stroke(Color.primary.opacity(0.08), lineWidth: 7)
                    Circle().trim(from: 0, to: goalFraction)
                        .stroke(activeDays >= weeklyGoal ? Color(red: 0.15, green: 0.65, blue: 0.55) : CaseWisePalette.accent,
                                style: StrokeStyle(lineWidth: 7, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .animation(.easeOut(duration: 0.4), value: goalFraction)
                    if activeDays >= weeklyGoal {
                        Image(systemName: "checkmark").font(.title3.weight(.bold))
                            .foregroundStyle(Color(red: 0.15, green: 0.65, blue: 0.55))
                    } else {
                        Text("\(activeDays)/\(weeklyGoal)").font(.subheadline.weight(.bold))
                    }
                }
                .scaledFrame(width: 58, height: 58)
                .accessibilityElement()
                .accessibilityLabel("\(activeDays) of \(weeklyGoal) active days")
            }

            HStack(spacing: 0) {
                ForEach(weekDays, id: \.self) { day in
                    let isToday = Calendar.current.isDateInToday(day)
                    let isActive = progress.isActiveDay(day)
                    let isFuture = day > Date() && !isToday
                    VStack(spacing: 8) {
                        Text(day.formatted(.dateTime.weekday(.narrow)))
                            .font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                        ZStack {
                            Circle().fill(isActive ? CaseWisePalette.primaryFill : Color.primary.opacity(isFuture ? 0.03 : 0.07))
                            if isActive {
                                Image(systemName: "checkmark").font(.caption.weight(.bold)).foregroundStyle(.white)
                            } else {
                                Text(day.formatted(.dateTime.day())).font(.caption.weight(.medium))
                                    .lineLimit(1).minimumScaleFactor(0.4).padding(4)
                                    .foregroundStyle(isFuture ? Color.secondary.opacity(0.6) : Color.secondary)
                            }
                        }
                        .scaledFrame(width: 30, height: 30, maxScale: 1.4)
                        .overlay { if isToday { Circle().stroke(CaseWisePalette.accent, lineWidth: 2) } }
                    }
                    .frame(maxWidth: .infinity)
                }
            }

            Text("A day counts when you read a case study or finish a quiz.")
                .font(.caption).foregroundStyle(.secondary)
        }
        .padding(16)
        .background(CaseWisePalette.softCard, in: RoundedRectangle(cornerRadius: 20))
    }

    private var weekDays: [Date] {
        let calendar = Calendar.current
        guard let start = calendar.dateInterval(of: .weekOfYear, for: Date())?.start else { return [] }
        return (0..<7).compactMap { calendar.date(byAdding: .day, value: $0, to: start) }
    }

    // MARK: Today's plan

    private var todaysPlan: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Today's plan").font(.callout.weight(.bold))
                Spacer()
                Text(Date.now.formatted(date: .abbreviated, time: .omitted)).font(.caption).foregroundStyle(.secondary)
            }
            if let planCase {
                Button { openPlanCase = true } label: {
                    planRow(step: 1, icon: "book", title: "Read the case study",
                            subtitle: planCase.title, done: caseStepDone)
                }.buttonStyle(.plain)
                Button { startPlanQuiz() } label: {
                    planRow(step: 2, icon: "questionmark", title: "Take the case quiz",
                            subtitle: planQuestions.isEmpty
                                ? (isGeneratingPlanQuiz ? "Preparing questions…"
                                   : (planQuestionsError != nil ? "No quiz could be generated for this case"
                                      : "Tap to generate questions with AI"))
                                : "\(planQuestions.count) questions · answers at the end",
                            done: quizStepDone)
                }
                .buttonStyle(.plain)
                .disabled(planQuestions.isEmpty && planQuestionsError != nil)
                if planComplete {
                    Label("Today's plan is complete. Come back tomorrow for the next case.", systemImage: "checkmark.seal.fill")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(CaseWisePalette.successText)
                        .padding(.top, 2)
                }
            } else if errorMessage == nil {
                Text("No case studies are available yet.").font(.footnote).foregroundStyle(.secondary)
            }

            ForEach(Array(extraPlanTasks.enumerated()), id: \.element.id) { offset, task in
                let step = (planCase == nil ? 0 : 2) + offset + 1
                Button { start(task) } label: {
                    planRow(step: step, icon: icon(for: task), title: task.title, subtitle: task.detail, done: false)
                }.buttonStyle(.plain)
            }
        }
    }

    private func icon(for task: StudyTask) -> String {
        switch task.kind {
        case .reviseWeakSubject(let subject): subject.symbol
        case .criticalThinkingAssessment: "lightbulb.max.fill"
        case .readCase, .readSummaries, .casePractice: "book"
        }
    }

    private func start(_ task: StudyTask) {
        switch task.kind {
        case .reviseWeakSubject(let subject): reviseSubject = subject
        case .criticalThinkingAssessment: showCriticalQuiz = true
        case .readCase, .readSummaries, .casePractice: break
        }
    }

    @ViewBuilder private var primaryButton: some View {
        let title: String = {
            if planCase == nil { return "Start a quiz" }
            if planComplete { return "Practise more questions" }
            if caseStepDone { return "Continue: take the quiz" }
            return "Start today's plan"
        }()
        Button {
            if planCase == nil || planComplete { showCriticalQuiz = true }
            else if caseStepDone { startPlanQuiz() }
            else { openPlanCase = true }
        } label: {
            Text(title)
                .font(.headline).foregroundStyle(.white)
                .frame(maxWidth: .infinity).frame(minHeight: 50).background(CaseWisePalette.primaryFill, in: Capsule())
        }
        .disabled(cases.isEmpty)
    }

    private func planRow(step: Int, icon: String, title: String, subtitle: String, done: Bool) -> some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 10)
                    .fill(done ? Color(red: 0.15, green: 0.65, blue: 0.55) : CaseWisePalette.accent.opacity(0.12))
                Image(systemName: done ? "checkmark" : icon).font(.subheadline.weight(.semibold))
                    .foregroundStyle(done ? Color.white : CaseWisePalette.accent)
            }
            .scaledFrame(width: 32, height: 32)
            VStack(alignment: .leading, spacing: 4) {
                Text("Step \(step) · \(title)").font(.caption.weight(.bold)).foregroundStyle(.secondary)
                Text(subtitle).font(.footnote.weight(.semibold)).foregroundStyle(.primary).lineLimit(2)
                    .multilineTextAlignment(.leading)
                    .strikethrough(done, color: .secondary)
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
        }
        .padding(12).background(CaseWisePalette.card, in: RoundedRectangle(cornerRadius: 20))
    }

    private func startPlanQuiz() {
        guard let planCase else { return }
        progress.markCaseCompleted(planCase.id)
        Task {
            do {
                let generated = try await quizStore.ensureQuestions(for: planCase)
                guard !generated.isEmpty else { return }
                quizSession = QuizSessionConfig(title: planCase.title, questions: generated, quizID: "case-\(planCase.id)")
            } catch {
                planQuestionsError = error.localizedDescription
            }
        }
    }

    private func loadPlanQuestions() async {
        guard let planCase else { return }
        planQuestionsError = nil
        do {
            try await quizStore.ensureQuestions(for: planCase)
        } catch {
            planQuestionsError = error.localizedDescription
        }
    }

    private func load() {
        do {
            cases = try CaseRepository.loadCases()
            choosePlanCase()
        } catch { errorMessage = error.localizedDescription }
    }

    /// Picks today's case once per day: the first unread case, else any unread case.
    private func choosePlanCase() {
        let today = Date.now.formatted(.iso8601.year().month().day())
        if planDay == today, cases.contains(where: { $0.id == planCaseID }) { return }
        planCaseID = unreadCases.first?.id ?? cases.first?.id ?? ""
        planDay = today
    }
}

struct MetricCard: View {
    let number: String
    let label: String
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(number).font(.title2.weight(.bold)).foregroundStyle(CaseWisePalette.ink)
            Text(label).font(.caption.weight(.medium)).foregroundStyle(.secondary)
        }.padding(12).frame(maxWidth: .infinity, alignment: .leading)
            .background(CaseWisePalette.softCard, in: RoundedRectangle(cornerRadius: 20))
    }
}

#Preview {
    NavigationStack {
        StudyPlannerView()
            .environmentObject(ProgressStore())
            .environment(GeneratedQuizStore())
    }
}
