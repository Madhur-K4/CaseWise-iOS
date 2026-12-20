import SwiftUI

struct StreakDetailView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var progress: ProgressStore
    @State private var visibleMonth = Calendar.current.dateInterval(of: .month, for: Date())?.start ?? Date()
    @State private var selectedDate: Date?
    @State private var casesByID: [String: LegalCase] = [:]

    private let weekdays: [String] = {
        let calendar = Calendar.current
        let symbols = calendar.veryShortWeekdaySymbols
        let first = calendar.firstWeekday - 1
        return Array(symbols[first...] + symbols[..<first])
    }()
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 4), count: 7)
    private var calendar: Calendar { Calendar.current }
    private var monthDays: Range<Int> { calendar.range(of: .day, in: .month, for: visibleMonth) ?? 1..<29 }
    private var leadingDays: Int {
        guard let first = calendar.date(from: calendar.dateComponents([.year, .month], from: visibleMonth)) else { return 0 }
        return (calendar.component(.weekday, from: first) - calendar.firstWeekday + 7) % 7
    }
    private var displayedActiveDays: Set<Int> { progress.activeDays(in: visibleMonth) }

    private static let doneGreen = Color(red: 0.16, green: 0.62, blue: 0.36)

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                header
                statsCard
                calendarCard
                if let selectedDate {
                    DayActivityCard(date: selectedDate, activity: progress.activity(on: selectedDate), casesByID: casesByID)
                        .transition(.opacity.combined(with: .move(edge: .top)))
                }
                Text("A day gets a green tick when you read a case study or complete a quiz. Tap a ticked date to see what you studied.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(20)
        }
        .scrollIndicators(.hidden)
        .background(CaseWisePalette.background)
        .toolbar(.hidden, for: .navigationBar)
        .navigationDestination(for: LegalCase.self) { CaseDetailView(legalCase: $0) }
        .task {
            casesByID = Dictionary(((try? CaseRepository.loadCases()) ?? []).map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
            if selectedDate == nil, progress.isActiveDay(.now) { selectedDate = calendar.startOfDay(for: .now) }
        }
    }

    // MARK: Pieces

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 4) {
                Text("\(progress.currentStreakDays) Day Streak")
                    .font(.title.bold())
                Text(progress.currentStreakDays == 0 ? "Read a case study or complete a quiz to start a streak." : "Keep it going — study something today.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button { dismiss() } label: {
                Image(systemName: "xmark")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .frame(width: 36, height: 36)
            }
            .buttonStyle(.plain)
            .glassEffect(.regular.interactive(), in: .circle)
            .accessibilityLabel("Close")
        }
    }

    private var statsCard: some View {
        HStack(spacing: 12) {
            stat("\(progress.currentStreakDays)", "Current", tint: .orange)
            Divider().frame(height: 34)
            stat("\(progress.longestStreakDays)", "Longest", tint: .primary)
            Divider().frame(height: 34)
            stat("\(progress.totalActiveDays)", "Active days", tint: Self.doneGreen)
        }
        .padding(16)
        .background(CaseWisePalette.card, in: .rect(cornerRadius: 18, style: .continuous))
    }

    private var calendarCard: some View {
        VStack(spacing: 14) {
            HStack {
                Text(visibleMonth.formatted(.dateTime.month(.wide).year()))
                    .font(.headline)
                Spacer()
                Button { moveMonth(-1) } label: {
                    Image(systemName: "chevron.left").frame(width: 32, height: 32)
                }
                .accessibilityLabel("Previous month")
                Button { moveMonth(1) } label: {
                    Image(systemName: "chevron.right").frame(width: 32, height: 32)
                }
                .disabled(isCurrentMonth)
                .accessibilityLabel("Next month")
            }
            .foregroundStyle(CaseWisePalette.ink)

            HStack(spacing: 4) {
                ForEach(Array(weekdays.enumerated()), id: \.offset) { _, day in
                    Text(day.uppercased())
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)
                }
            }

            LazyVGrid(columns: columns, spacing: 6) {
                ForEach(0..<leadingDays, id: \.self) { _ in Color.clear.frame(height: 46) }
                ForEach(monthDays, id: \.self) { day in
                    dayCell(day)
                }
            }
        }
        .padding(16)
        .background(CaseWisePalette.card, in: .rect(cornerRadius: 20, style: .continuous))
    }

    private func dayCell(_ day: Int) -> some View {
        let date = dateFor(day: day)
        let isActive = displayedActiveDays.contains(day)
        let isToday = date.map { calendar.isDateInToday($0) } ?? false
        let isSelected = date.flatMap { d in selectedDate.map { calendar.isDate($0, inSameDayAs: d) } } ?? false
        let isFuture = date.map { $0 > Date() } ?? false

        return Button {
            guard let date else { return }
            withAnimation(.snappy) {
                selectedDate = isSelected ? nil : calendar.startOfDay(for: date)
            }
        } label: {
            VStack(spacing: 2) {
                Text("\(day)")
                    .font(.subheadline.weight(isToday || isActive ? .semibold : .regular).monospacedDigit())
                    .foregroundStyle(isFuture ? Color.secondary.opacity(0.5) : (isToday ? Color.orange : CaseWisePalette.ink))
                Group {
                    if isActive {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.white, Self.doneGreen)
                    } else {
                        Circle().fill(Color.clear).frame(width: 15, height: 15)
                    }
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: 46)
            .background {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(isSelected ? Self.doneGreen.opacity(0.14) : Color.clear)
            }
            .overlay {
                if isSelected {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .strokeBorder(Self.doneGreen.opacity(0.6), lineWidth: 1.5)
                }
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .disabled(isFuture)
        .accessibilityLabel(date.map { $0.formatted(date: .complete, time: .omitted) } ?? "\(day)")
        .accessibilityValue(isActive ? "Studied" : "No activity")
    }

    // MARK: Helpers

    private func dateFor(day: Int) -> Date? {
        var components = calendar.dateComponents([.year, .month], from: visibleMonth)
        components.day = day
        return calendar.date(from: components)
    }

    private var isCurrentMonth: Bool {
        calendar.isDate(visibleMonth, equalTo: Date(), toGranularity: .month)
    }

    private func moveMonth(_ amount: Int) {
        guard let moved = calendar.date(byAdding: .month, value: amount, to: visibleMonth) else { return }
        if amount < 0 || moved <= (calendar.dateInterval(of: .month, for: Date())?.start ?? Date()) {
            visibleMonth = moved
        }
    }

    private func stat(_ value: String, _ title: String, tint: Color) -> some View {
        VStack(spacing: 4) {
            Text(value).font(.title2.bold().monospacedDigit()).foregroundStyle(tint)
            Text(title).font(.caption2.weight(.semibold)).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}

/// What the student studied on one calendar day.
private struct DayActivityCard: View {
    let date: Date
    let activity: DayActivity
    let casesByID: [String: LegalCase]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text(date.formatted(.dateTime.weekday(.wide).day().month(.wide)))
                    .font(.headline)
                Spacer()
                if !activity.isEmpty {
                    Label("Done", systemImage: "checkmark.circle.fill")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Color(red: 0.16, green: 0.62, blue: 0.36))
                }
            }

            if activity.isEmpty {
                Text("Nothing studied on this day.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                if !activity.caseIDs.isEmpty {
                    sectionTitle("CASES READ")
                    ForEach(activity.caseIDs, id: \.self) { id in
                        if let legalCase = casesByID[id] {
                            NavigationLink(value: legalCase) {
                                row(icon: "book.closed.fill", title: legalCase.title, subtitle: legalCase.displayCategory, chevron: true)
                            }
                            .buttonStyle(.plain)
                        } else {
                            row(icon: "book.closed.fill", title: "Case \(id)", subtitle: nil, chevron: false)
                        }
                    }
                }
                if !activity.quizAttempts.isEmpty {
                    sectionTitle("QUIZZES")
                    ForEach(activity.quizAttempts) { attempt in
                        row(icon: "checklist",
                            title: quizName(attempt.quizID),
                            subtitle: "\(attempt.correctAnswers) of \(attempt.totalQuestions) correct · \(attempt.percentage)% · \(attempt.completedAt.formatted(date: .omitted, time: .shortened))",
                            chevron: false)
                    }
                }
                if activity.totalStudySeconds >= 60 {
                    sectionTitle("STUDY TIME")
                    ForEach(activity.studySecondsByCategory.sorted { $0.value > $1.value }, id: \.key) { category, seconds in
                        row(icon: "clock.fill", title: category, subtitle: duration(seconds), chevron: false)
                    }
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(CaseWisePalette.card, in: .rect(cornerRadius: 20, style: .continuous))
    }

    private func sectionTitle(_ text: String) -> some View {
        Text(text)
            .font(.caption2.weight(.bold))
            .tracking(0.8)
            .foregroundStyle(.secondary)
            .padding(.top, 2)
    }

    private func row(icon: String, title: String, subtitle: String?, chevron: Bool) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(CaseWisePalette.ink)
                .frame(width: 32, height: 32)
                .background(CaseWisePalette.chip, in: .rect(cornerRadius: 9, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(CaseWisePalette.ink)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                if let subtitle {
                    Text(subtitle).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                }
            }
            Spacer(minLength: 0)
            if chevron {
                Image(systemName: "chevron.right").font(.caption.weight(.semibold)).foregroundStyle(.tertiary)
            }
        }
        .contentShape(.rect)
    }

    private func quizName(_ quizID: String) -> String {
        if quizID.hasPrefix("case-"), let legalCase = casesByID[String(quizID.dropFirst(5))] {
            return "Quiz · \(legalCase.title)"
        }
        switch quizID {
        case "criminal-law-critical-thinking": return "Critical Thinking Quiz"
        case "criminal-law-topic-quiz": return "Subject-wise practice"
        default: return "Quiz"
        }
    }

    private func duration(_ seconds: Int) -> String {
        let minutes = seconds / 60
        return minutes >= 60 ? "\(minutes / 60) h \(minutes % 60) min" : "\(minutes) min"
    }
}

#Preview {
    NavigationStack { StreakDetailView().environmentObject(ProgressStore()) }
        .environment(SyllabusStore())
}
