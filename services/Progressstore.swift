import Foundation
import Combine

nonisolated struct QuizAttempt: Codable, Identifiable, Sendable {
    let id: UUID
    let quizID: String
    let correctAnswers: Int
    let totalQuestions: Int
    let completedAt: Date

    var percentage: Int { totalQuestions == 0 ? 0 : Int((Double(correctAnswers) / Double(totalQuestions) * 100).rounded()) }
}

@MainActor
final class ProgressStore: ObservableObject {
    @Published private(set) var bookmarkedCaseIDs: Set<String> = []
    @Published private(set) var bookmarkedQuestionIDs: Set<String> = []
    @Published private(set) var completedCaseIDs: Set<String> = []
    @Published private(set) var quizScores: [String: Int] = [:]
    @Published private(set) var quizAttempts: [QuizAttempt] = []
    @Published private(set) var caseCompletionDates: [String: Date] = [:]
    @Published private(set) var studySecondsByDay: [String: [String: Int]] = [:]
    /// Days on which the student marked a case study as read, including re-reads.
    @Published private(set) var caseReadDayKeys: Set<String> = []
    /// Case IDs read on each day ("yyyy-MM-dd"), in reading order. Shown on the streak calendar.
    @Published private(set) var casesReadByDay: [String: [String]] = [:]

    private let defaults: UserDefaults
    private let bookmarksKey = "casewise.bookmarkedCaseIDs"
    private let questionBookmarksKey = "casewise.bookmarkedQuestionIDs"
    private let completedKey = "casewise.completedCaseIDs"
    private let scoresKey = "casewise.quizScores"
    private let attemptsKey = "casewise.quizAttempts"
    private let completionDatesKey = "casewise.caseCompletionDates"
    private let studySecondsKey = "casewise.studySecondsByDay"
    private let caseReadDaysKey = "casewise.caseReadDays"
    private let casesReadByDayKey = "casewise.casesReadByDay"
    private var activeSession: (startedAt: Date, category: String)?

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        bookmarkedCaseIDs = Set(defaults.stringArray(forKey: bookmarksKey) ?? [])
        bookmarkedQuestionIDs = Set(defaults.stringArray(forKey: questionBookmarksKey) ?? [])
        completedCaseIDs = Set(defaults.stringArray(forKey: completedKey) ?? [])
        caseReadDayKeys = Set(defaults.stringArray(forKey: caseReadDaysKey) ?? [])
        quizScores = defaults.dictionary(forKey: scoresKey) as? [String: Int] ?? [:]
        if let data = defaults.data(forKey: attemptsKey),
           let attempts = try? JSONDecoder().decode([QuizAttempt].self, from: data) {
            quizAttempts = attempts
        }
        if let data = defaults.data(forKey: completionDatesKey),
           let dates = try? JSONDecoder().decode([String: Date].self, from: data) {
            caseCompletionDates = dates
        }
        if let data = defaults.data(forKey: casesReadByDayKey),
           let log = try? JSONDecoder().decode([String: [String]].self, from: data) {
            casesReadByDay = log
        }
        if let data = defaults.data(forKey: studySecondsKey),
           let durations = try? JSONDecoder().decode([String: [String: Int]].self, from: data) {
            studySecondsByDay = durations
        }
    }

    func toggleBookmark(for caseID: String) {
        if !bookmarkedCaseIDs.insert(caseID).inserted { bookmarkedCaseIDs.remove(caseID) }
        defaults.set(bookmarkedCaseIDs.sorted(), forKey: bookmarksKey)
    }

    func toggleQuestionBookmark(for questionID: String) {
        if !bookmarkedQuestionIDs.insert(questionID).inserted { bookmarkedQuestionIDs.remove(questionID) }
        defaults.set(bookmarkedQuestionIDs.sorted(), forKey: questionBookmarksKey)
    }

    /// Records that the student read a case study today. Reading counts towards the streak
    /// every time; the case is added to completed cases the first time.
    func markCaseCompleted(_ caseID: String) {
        let today = Self.dayKey(for: Date())
        if caseReadDayKeys.insert(today).inserted {
            defaults.set(caseReadDayKeys.sorted(), forKey: caseReadDaysKey)
        }
        if !casesReadByDay[today, default: []].contains(caseID) {
            casesReadByDay[today, default: []].append(caseID)
            persist(casesReadByDay, key: casesReadByDayKey)
        }
        guard completedCaseIDs.insert(caseID).inserted else { return }
        defaults.set(completedCaseIDs.sorted(), forKey: completedKey)
        caseCompletionDates[caseID] = Date()
        persist(caseCompletionDates, key: completionDatesKey)
    }

    func saveQuizScore(quizID: String, score: Int) {
        quizScores[quizID] = score
        defaults.set(quizScores, forKey: scoresKey)
    }

    func recordQuizAttempt(quizID: String, correctAnswers: Int, totalQuestions: Int) {
        let safeTotal = max(totalQuestions, 0)
        let attempt = QuizAttempt(id: UUID(), quizID: quizID, correctAnswers: min(max(correctAnswers, 0), safeTotal), totalQuestions: safeTotal, completedAt: Date())
        quizAttempts.insert(attempt, at: 0)
        saveQuizScore(quizID: quizID, score: attempt.percentage)
        persist(quizAttempts, key: attemptsKey)
    }

    func beginStudySession(category: String) {
        guard activeSession == nil else { return }
        activeSession = (Date(), category)
    }

    func endStudySession() {
        guard let session = activeSession else { return }
        activeSession = nil
        let elapsed = max(0, Int(Date().timeIntervalSince(session.startedAt)))
        guard elapsed > 0 else { return }
        let day = Self.dayKey(for: session.startedAt)
        studySecondsByDay[day, default: [:]][session.category, default: 0] += elapsed
        persist(studySecondsByDay, key: studySecondsKey)
    }

    var todayStudySecondsByCategory: [String: Int] {
        studySecondsByDay[Self.dayKey(for: Date())] ?? [:]
    }

    var todayStudyMinutes: Int {
        todayStudySecondsByCategory.values.reduce(0, +) / 60
    }

    var averageQuizScore: Int? {
        guard !quizAttempts.isEmpty else { return nil }
        return Int((Double(quizAttempts.map(\.percentage).reduce(0, +)) / Double(quizAttempts.count)).rounded())
    }

    /// Streak days: a case study read or a quiz completed. Time spent browsing doesn't count.
    var activeDayKeys: Set<String> {
        var keys = Set(quizAttempts.map { Self.dayKey(for: $0.completedAt) })
        keys.formUnion(caseCompletionDates.values.map { Self.dayKey(for: $0) })
        keys.formUnion(caseReadDayKeys)
        return keys
    }

    var currentStreakDays: Int {
        let calendar = Calendar.current
        var cursor = calendar.startOfDay(for: Date())
        let keys = activeDayKeys
        if !keys.contains(Self.dayKey(for: cursor)),
           let yesterday = calendar.date(byAdding: .day, value: -1, to: cursor) {
            cursor = yesterday
        }
        var count = 0
        while keys.contains(Self.dayKey(for: cursor)) {
            count += 1
            guard let previous = calendar.date(byAdding: .day, value: -1, to: cursor) else { break }
            cursor = previous
        }
        return count
    }

    var longestStreakDays: Int {
        let dates = activeDayKeys.compactMap(Self.date(fromDayKey:)).sorted()
        guard !dates.isEmpty else { return 0 }
        var longest = 1
        var current = 1
        let calendar = Calendar.current
        for index in 1..<dates.count {
            let days = calendar.dateComponents([.day], from: dates[index - 1], to: dates[index]).day ?? 0
            if days == 1 {
                current += 1
                longest = max(longest, current)
            } else if days > 1 {
                current = 1
            }
        }
        return longest
    }

    var totalActiveDays: Int { activeDayKeys.count }

    func activeDays(in month: Date) -> Set<Int> {
        let calendar = Calendar.current
        return Set(activeDayKeys.compactMap { key in
            guard let date = Self.date(fromDayKey: key), calendar.isDate(date, equalTo: month, toGranularity: .month),
                  calendar.isDate(date, equalTo: month, toGranularity: .year) else { return nil }
            return calendar.component(.day, from: date)
        })
    }

    /// Whether the student read a case study or completed a quiz on `date`'s day.
    func isActiveDay(_ date: Date) -> Bool {
        activeDayKeys.contains(Self.dayKey(for: date))
    }

    /// Everything the student did on `date`'s day: cases read, quizzes completed and study time.
    func activity(on date: Date) -> DayActivity {
        let key = Self.dayKey(for: date)
        var caseIDs = casesReadByDay[key] ?? []
        // Older installs only kept the first completion date of each case.
        for (caseID, completedAt) in caseCompletionDates.sorted(by: { $0.value < $1.value })
        where Self.dayKey(for: completedAt) == key && !caseIDs.contains(caseID) {
            caseIDs.append(caseID)
        }
        let attempts = quizAttempts
            .filter { Self.dayKey(for: $0.completedAt) == key }
            .sorted { $0.completedAt < $1.completedAt }
        return DayActivity(caseIDs: caseIDs, quizAttempts: attempts, studySecondsByCategory: studySecondsByDay[key] ?? [:])
    }

    /// Whether a quiz with this ID was completed today.
    func completedQuizToday(_ quizID: String) -> Bool {
        let today = Self.dayKey(for: Date())
        return quizAttempts.contains { $0.quizID == quizID && Self.dayKey(for: $0.completedAt) == today }
    }

    func activeDaysThisWeek() -> Int {
        guard let interval = Calendar.current.dateInterval(of: .weekOfYear, for: Date()) else { return 0 }
        return activeDayKeys.compactMap(Self.date(fromDayKey:)).filter { interval.contains($0) }.count
    }

    func resetAllProgress() {
        bookmarkedCaseIDs = []
        bookmarkedQuestionIDs = []
        completedCaseIDs = []
        quizScores = [:]
        quizAttempts = []
        caseCompletionDates = [:]
        studySecondsByDay = [:]
        caseReadDayKeys = []
        casesReadByDay = [:]
        activeSession = nil
        [bookmarksKey, questionBookmarksKey, completedKey, scoresKey, attemptsKey, completionDatesKey, studySecondsKey, caseReadDaysKey, casesReadByDayKey]
            .forEach(defaults.removeObject(forKey:))
    }

    func isBookmarked(_ caseID: String) -> Bool { bookmarkedCaseIDs.contains(caseID) }
    func isQuestionBookmarked(_ questionID: String) -> Bool { bookmarkedQuestionIDs.contains(questionID) }
    func isCompleted(_ caseID: String) -> Bool { completedCaseIDs.contains(caseID) }

    private func persist<T: Encodable>(_ value: T, key: String) {
        if let data = try? JSONEncoder().encode(value) { defaults.set(data, forKey: key) }
    }

    private static func dayKey(for date: Date) -> String {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.timeZone = .current
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }

    private static func date(fromDayKey key: String) -> Date? {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.timeZone = .current
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.date(from: key)
    }
}

/// One day of learning activity, shown when a date on the streak calendar is tapped.
struct DayActivity {
    let caseIDs: [String]
    let quizAttempts: [QuizAttempt]
    let studySecondsByCategory: [String: Int]

    var totalStudySeconds: Int { studySecondsByCategory.values.reduce(0, +) }
    var isEmpty: Bool { caseIDs.isEmpty && quizAttempts.isEmpty && totalStudySeconds == 0 }
}

// MARK: - Syllabus completion

/// Learning completion for a syllabus topic, unit or subject, derived from completed cases.
/// It reflects the student's study only and never the court case's status.
nonisolated struct SyllabusCompletion: Equatable, Sendable {
    let completedCases: Int
    let mappedCases: Int

    var hasMappedCases: Bool { mappedCases > 0 }
    var isComplete: Bool { hasMappedCases && completedCases == mappedCases }
    var fraction: Double { mappedCases == 0 ? 0 : Double(completedCases) / Double(mappedCases) }
}

extension ProgressStore {
    /// Completion across the case studies mapped to a topic, unit or subject.
    func completion(ofMappedCases caseIDs: Set<String>) -> SyllabusCompletion {
        SyllabusCompletion(completedCases: caseIDs.intersection(completedCaseIDs).count, mappedCases: caseIDs.count)
    }
}
