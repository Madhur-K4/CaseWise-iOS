import SwiftUI

/// Read-only display of a syllabus hierarchy, shared by review and settings.
struct SyllabusOutlineView: View {
    let syllabus: Syllabus
    /// When true (saved syllabus), topics link to mapped case studies and units to practice.
    var isInteractive = false
    @State private var questions: [QuizQuestion] = []

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            ForEach(syllabus.semesters) { semester in
                VStack(alignment: .leading, spacing: 10) {
                    Text(semester.title ?? "Semester not stated")
                        .font(.title3.weight(.bold))
                        .foregroundStyle(semester.title == nil ? SyllabusTheme.secondaryText : SyllabusTheme.heading)
                        .accessibilityAddTraits(.isHeader)

                    ForEach(semester.subjects) { subject in
                        SubjectCard(subject: subject, isInteractive: isInteractive, questions: questions)
                    }
                }
            }
        }
        .task {
            guard isInteractive else { return }
            questions = (try? CaseRepository.loadQuizQuestions()) ?? []
        }
    }
}

private struct SubjectCard: View {
    let subject: SyllabusSubject
    let isInteractive: Bool
    let questions: [QuizQuestion]
    @State private var isExpanded = false

    private var summary: String {
        let units = subject.units.count(where: { $0.title != nil })
        let topics = subject.topicCount
        var parts: [String] = []
        if units > 0 { parts.append(units == 1 ? "1 unit" : "\(units) units") }
        parts.append(topics == 1 ? "1 topic" : "\(topics) topics")
        return parts.joined(separator: " · ")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button {
                withAnimation(.snappy) { isExpanded.toggle() }
            } label: {
                HStack(spacing: 14) {
                    Image(systemName: "book.closed")
                        .font(.title3)
                        .foregroundStyle(CaseWisePalette.ink.opacity(0.75))
                        .frame(width: 44, height: 44)
                        .background(SyllabusTheme.iconTile, in: .rect(cornerRadius: 10))

                    VStack(alignment: .leading, spacing: 3) {
                        if let code = subject.code {
                            Text(code)
                                .font(.caption2.weight(.semibold))
                                .tracking(0.5)
                                .foregroundStyle(SyllabusTheme.secondaryText)
                        }
                        Text(subject.title ?? "Subject title not stated")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(subject.title == nil ? SyllabusTheme.secondaryText : SyllabusTheme.ink)
                            .multilineTextAlignment(.leading)
                        Text(summary)
                            .font(.caption)
                            .foregroundStyle(SyllabusTheme.secondaryText)
                        if isInteractive {
                            MappedCompletionText(caseIDsKey: .subject(subject.id))
                        }
                    }
                    Spacer()
                    Image(systemName: "chevron.down")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(Color.gray.opacity(0.5))
                        .rotationEffect(.degrees(isExpanded ? 180 : 0))
                }
                .padding(12)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityValue(isExpanded ? "Expanded" : "Collapsed")

            if isExpanded {
                VStack(alignment: .leading, spacing: 14) {
                    ForEach(subject.units) { unit in
                        UnitSection(subject: subject, unit: unit, isInteractive: isInteractive, questions: questions)
                    }
                }
                .padding(.horizontal, 14)
                .padding(.bottom, 14)
                .transition(.opacity)
            }
        }
        .background(SyllabusTheme.card, in: .rect(cornerRadius: 14))
    }
}

private struct UnitSection: View {
    @Environment(SyllabusStore.self) private var store
    let subject: SyllabusSubject
    let unit: SyllabusUnit
    let isInteractive: Bool
    let questions: [QuizQuestion]

    private var unitQuestionIDs: [String] {
        let caseIDs = store.caseIDs(inUnit: unit.id)
        return questions.filter { caseIDs.contains($0.caseID) }.map(\.id)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline) {
                if let title = unit.title {
                    Text(title)
                        .font(.footnote.weight(.bold))
                        .foregroundStyle(SyllabusTheme.heading)
                }
                Spacer(minLength: 4)
                if isInteractive, !unitQuestionIDs.isEmpty {
                    NavigationLink("Practice unit") { QuizQuestionsView(questionIDs: unitQuestionIDs) }
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(SyllabusTheme.accent)
                }
            }
            if isInteractive {
                MappedCompletionText(caseIDsKey: .unit(unit.id))
            }
            ForEach(unit.topics) { topic in
                VStack(alignment: .leading, spacing: 3) {
                    if isInteractive {
                        NavigationLink {
                            SyllabusTopicDetailView(location: SyllabusTopicLocation(subject: subject, unit: unit, topic: topic, order: 0))
                        } label: {
                            HStack(alignment: .firstTextBaseline, spacing: 8) {
                                Circle().fill(SyllabusTheme.ink.opacity(0.5)).frame(width: 4, height: 4)
                                Text(topic.title)
                                    .font(.footnote)
                                    .foregroundStyle(SyllabusTheme.ink)
                                    .multilineTextAlignment(.leading)
                                Spacer(minLength: 4)
                                let count = store.caseIDs(inTopic: topic.id).count
                                if count > 0 {
                                    Text(count == 1 ? "1 case" : "\(count) cases")
                                        .font(.caption2.weight(.semibold))
                                        .foregroundStyle(SyllabusTheme.accent)
                                }
                                Image(systemName: "chevron.right")
                                    .font(.caption2.weight(.semibold))
                                    .foregroundStyle(Color.gray.opacity(0.5))
                            }
                            .padding(.vertical, 6)
                            .contentShape(.rect) // the gap between title and chevron is tappable too
                        }
                        .buttonStyle(.plain)
                    } else {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Circle().fill(SyllabusTheme.ink.opacity(0.5)).frame(width: 4, height: 4)
                        Text(topic.title)
                            .font(.footnote)
                            .foregroundStyle(SyllabusTheme.ink)
                    }
                    }
                    ForEach(Array(topic.subtopics.enumerated()), id: \.offset) { _, subtopic in
                        HStack(alignment: .firstTextBaseline, spacing: 8) {
                            Text("–").font(.caption).foregroundStyle(SyllabusTheme.secondaryText)
                            Text(subtopic)
                                .font(.caption)
                                .foregroundStyle(SyllabusTheme.secondaryText)
                        }
                        .padding(.leading, 14)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 2)
        .overlay(alignment: .top) {
            Rectangle().fill(Color.primary.opacity(0.06)).frame(height: 1).offset(y: -8)
        }
    }
}

/// University and programme rows. Missing values are shown as missing, never guessed.
struct SyllabusDetailsCard: View {
    let syllabus: Syllabus

    var body: some View {
        VStack(spacing: 0) {
            row(title: "University", value: syllabus.university)
            Divider().padding(.leading, 16)
            row(title: "Programme", value: syllabus.programme)
        }
        .background(SyllabusTheme.card, in: .rect(cornerRadius: 14))
    }

    private func row(title: String, value: String?) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text(title)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(SyllabusTheme.secondaryText)
                .frame(width: 88, alignment: .leading)
            Text(value ?? "Not found in document")
                .font(.subheadline.weight(value == nil ? .regular : .semibold))
                .italic(value == nil)
                .foregroundStyle(value == nil ? SyllabusTheme.secondaryText : SyllabusTheme.ink)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .accessibilityElement(children: .combine)
    }
}

/// "2 of 3 mapped case studies read" for a unit or subject, from ProgressStore.
private struct MappedCompletionText: View {
    enum Key { case unit(UUID), subject(UUID) }

    @Environment(SyllabusStore.self) private var store
    @EnvironmentObject private var progress: ProgressStore
    let caseIDsKey: Key

    var body: some View {
        let caseIDs: Set<String> = switch caseIDsKey {
        case .unit(let id): store.caseIDs(inUnit: id)
        case .subject(let id): store.caseIDs(inSubject: id)
        }
        let completion = progress.completion(ofMappedCases: caseIDs)
        if completion.hasMappedCases {
            Text(completion.isComplete
                 ? "All \(completion.mappedCases) mapped case studies read"
                 : "\(completion.completedCases) of \(completion.mappedCases) mapped case studies read")
                .font(.caption2.weight(.medium))
                .foregroundStyle(completion.isComplete ? SyllabusTheme.successText : SyllabusTheme.secondaryText)
        }
    }
}
