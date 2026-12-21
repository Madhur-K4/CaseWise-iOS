//
//  PerformanceView.swift
//  com.srmist.casewise
//
//  Created by user@21 on 25/10/26.
//

import Foundation
import SwiftUI

struct ReviewItem: Identifiable {
    let id = UUID()
    let title: String
    let subtitle: String
}

struct PerformanceView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var progress: ProgressStore

    var onReturnHome: (() -> Void)? = nil
    private var attempts: [QuizAttempt] { progress.quizAttempts }
    private var scorePercentage: Int { progress.averageQuizScore ?? 0 }
    private var correctCount: Int { attempts.reduce(0) { $0 + $1.correctAnswers } }
    private var totalQuestions: Int { attempts.reduce(0) { $0 + $1.totalQuestions } }
    private var reviewItems: [ReviewItem] {
        attempts.prefix(10).map { attempt in
            ReviewItem(
                title: "\(quizName(attempt.quizID)) · \(attempt.percentage)%",
                subtitle: "\(attempt.correctAnswers) of \(attempt.totalQuestions) correct · \(attempt.completedAt.formatted(date: .abbreviated, time: .shortened))"
            )
        }
    }
    
    @State private var caseTitles: [String: String] = [:]

    /// A readable name for each kind of quiz attempt.
    private func quizName(_ quizID: String) -> String {
        if quizID.hasPrefix("case-"), let title = caseTitles[String(quizID.dropFirst(5))] { return title }
        switch quizID {
        case "criminal-law-critical-thinking": return "Critical Thinking"
        case "criminal-law-topic-quiz": return "Subject-wise practice"
        default: return "Criminal Law Quiz"
        }
    }

    private var performanceReportText: String {
        """
        CASEWISE PERFORMANCE REPORT
        Completed quiz sessions: \(attempts.count)
        Average score: \(progress.averageQuizScore.map { "\($0)%" } ?? "No attempts yet")
        Correct answers: \(correctCount) of \(totalQuestions)
        Cases marked read: \(progress.completedCaseIDs.count)
        Bookmarked cases: \(progress.bookmarkedCaseIDs.count)
        """
    }
    
    var body: some View {
        ZStack {
            CaseWisePalette.background
                .ignoresSafeArea()
            
            VStack(spacing: 0) {
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 32) {
                        
                        // Score Ring & Result Metric Box
                        AdaptiveRow(spacing: 20) {
                            ZStack {
                                Circle()
                                    .stroke(Color.gray.opacity(0.18), lineWidth: 10)
                                    .scaledFrame(width: 104, height: 104)
                                
                                Circle()
                                    .trim(from: 0, to: CGFloat(scorePercentage) / 100.0)
                                    .stroke(
                                        CaseWisePalette.accent,
                                        style: StrokeStyle(lineWidth: 10, lineCap: .round)
                                    )
                                    .rotationEffect(.degrees(-90))
                                    .scaledFrame(width: 104, height: 104)
                                
                                VStack(spacing: 2) {
                                    Text(attempts.isEmpty ? "—" : "\(scorePercentage)%")
                                        .font(.title2.weight(.bold))
                                        .foregroundColor(CaseWisePalette.ink)
                                    
                                    Text(attempts.isEmpty ? "No score" : "Average")
                                        .font(.caption.weight(.medium))
                                        .foregroundColor(Color.secondary)
                                }
                            }
                            
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Your Result")
                                    .font(.caption.weight(.bold))
                                    .foregroundColor(Color.secondary)
                                
                                Text(attempts.isEmpty ? "No quiz results yet" : "\(attempts.count) completed sessions")
                                    .font(.title3.weight(.bold))
                                    .foregroundColor(CaseWisePalette.accent)
                                
                                Text(attempts.isEmpty ? "Complete an offline quiz to see your results here." : "\(correctCount) of \(totalQuestions) answers correct across your saved quiz history.")
                                    .font(.footnote)
                                    .foregroundColor(Color.secondary)
                                    
                            }
                        }
                        .padding(.top, 8)
                        
                        // Recommended Review Section
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Recent Quiz History")
                                .font(.headline)
                                .foregroundColor(CaseWisePalette.ink)
                            
                            if reviewItems.isEmpty {
                                Text("Completed quiz attempts will appear here.")
                                    .font(.subheadline).foregroundColor(Color.secondary)
                                    .frame(maxWidth: .infinity, alignment: .leading).padding(16)
                                    .background(CaseWisePalette.card).cornerRadius(20)
                            } else {
                            VStack(spacing: 0) {
                                ForEach(Array(reviewItems.enumerated()), id: \.element.id) { index, item in
                                    HStack(spacing: 12) {
                                        Image(systemName: "chart.bar.fill")
                                            .font(.footnote.weight(.bold))
                                            .foregroundColor(CaseWisePalette.accent)
                                            .scaledFrame(width: 32, height: 32)
                                            .background(CaseWisePalette.accent.opacity(0.12), in: Circle())
                                        VStack(alignment: .leading, spacing: 4) {
                                            Text(item.title).font(.subheadline.weight(.bold)).foregroundColor(CaseWisePalette.ink)
                                            Text(item.subtitle).font(.caption.weight(.medium)).foregroundColor(Color.secondary)
                                        }
                                        Spacer(minLength: 0)
                                    }
                                    .padding(.horizontal, 16)
                                    .padding(.vertical, 16)
                                    
                                    if index < reviewItems.count - 1 {
                                        Divider()
                                            .padding(.leading, 62)
                                    }
                                }
                            }
                            .background(CaseWisePalette.card)
                            .cornerRadius(20)
                            .shadow(color: Color.black.opacity(0.02), radius: 6, x: 0, y: 3)
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 24)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                
                // Only when opened from a quiz; otherwise the navigation bar's Back button is enough.
                if let onReturnHome {
                Button(action: {
                    dismiss()
                    onReturnHome()
                }) {
                    Text("Return to Quiz")
                        .font(.headline)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .frame(minHeight: 50)
                        .background(CaseWisePalette.primaryFill)
                        .cornerRadius(26)
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 12)
                }
            }
        }
        .navigationTitle("Performance")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                ShareLink(item: performanceReportText,
                          subject: Text("CaseWise Performance Report"),
                          message: Text(performanceReportText))
            }
        }
        .task {
            caseTitles = Dictionary(uniqueKeysWithValues: ((try? CaseRepository.loadCases()) ?? []).map { ($0.id, $0.title) })
        }
    }
}

#Preview {
    NavigationStack { PerformanceView().environmentObject(ProgressStore()) }
}
