//
//  QuizQuestionsView.swift
//  com.srmist.casewise
//
//  Created by user@21 on 25/10/26.
//

import Foundation
import SwiftUI

struct QuizOption: Identifiable {
    let id = UUID()
    let text: String
}

struct QuizQuestion {
    let category: String
    let questionText: String
    let hintText: String
    let options: [QuizOption]
    let correctOptionIndex: Int
    let whyRightText: String
    let keyTakeawayText: String
}

struct QuizQuestionsView: View {
    @Environment(\.dismiss) private var dismiss
    
    @State private var currentQuestionIndex = 0
    @State private var selectedOptionIndex: Int? = nil
    @State private var navigateToFeedback = false
    @State private var showHint = false
    
    // 5 Quiz Questions with Hints
    let questions: [QuizQuestion] = [
        QuizQuestion(
            category: "MANEKA GANDHI",
            questionText: "What was the core issue in the Maneka Gandhi case?",
            hintText: "Think about personal travel documents and procedural fairness.",
            options: [
                QuizOption(text: "Right to privacy under Article 21"),
                QuizOption(text: "Impounding of passport without a hearing"),
                QuizOption(text: "Preventive detention without trial"),
                QuizOption(text: "Freedom of speech and press restrictions")
            ],
            correctOptionIndex: 1,
            whyRightText: "The passport authority impounded Maneka Gandhi's passport under Section 10(3)(c) of the Passports Act without disclosing reasons or offering an opportunity to be heard.",
            keyTakeawayText: "Audi alteram partem (right to be heard) is a mandatory component of natural justice."
        ),
        QuizQuestion(
            category: "MANEKA GANDHI",
            questionText: "Which Article guarantees the right to personal liberty?",
            hintText: "It is considered the core bedrock of Part III of the Constitution.",
            options: [
                QuizOption(text: "Article 14"),
                QuizOption(text: "Article 19"),
                QuizOption(text: "Article 21"),
                QuizOption(text: "Article 32")
            ],
            correctOptionIndex: 2,
            whyRightText: "Article 21 states that no person shall be deprived of his life or personal liberty except according to procedure established by law.",
            keyTakeawayText: "Article 21 covers the fundamental right to life and personal liberty."
        ),
        QuizQuestion(
            category: "MANEKA GANDHI",
            questionText: "Which principle best reflects the court's approach in Maneka Gandhi?",
            hintText: "The procedure must not be arbitrary, fanciful, or oppressive.",
            options: [
                QuizOption(text: "Any prescribed procedure is valid"),
                QuizOption(text: "Only Parliament can restrict liberty"),
                QuizOption(text: "The procedure must be fair, just and reasonable"),
                QuizOption(text: "Fundamental rights operate separately")
            ],
            correctOptionIndex: 2,
            whyRightText: "In Maneka Gandhi, the Court expanded Article 21. A law affecting personal liberty must follow a procedure that is not arbitrary, fanciful or oppressive.",
            keyTakeawayText: "Article 21 protects substantive fairness, not merely formal procedure."
        ),
        QuizQuestion(
            category: "MANEKA GANDHI",
            questionText: "How did the court view Articles 14, 19, and 21?",
            hintText: "Think of a three-sided geometric shape symbolizing unity.",
            options: [
                QuizOption(text: "They operate completely in silos"),
                QuizOption(text: "They form an integrated golden triangle"),
                QuizOption(text: "Article 21 overrides Articles 14 and 19"),
                QuizOption(text: "Only Article 14 applies to citizens")
            ],
            correctOptionIndex: 1,
            whyRightText: "The Supreme Court ruled that Articles 14, 19, and 21 do not operate in isolation. A law depriving personal liberty under Article 21 must also satisfy the tests of Article 14 (non-arbitrariness) and Article 19.",
            keyTakeawayText: "Articles 14, 19, and 21 form an interlinked 'Golden Triangle' in Constitutional Law."
        ),
        QuizQuestion(
            category: "MANEKA GANDHI",
            questionText: "What requirement was added to 'procedure established by law'?",
            hintText: "An American constitutional concept introduced to Indian jurisprudence.",
            options: [
                QuizOption(text: "Due process of law elements"),
                QuizOption(text: "Mandatory presidential assent"),
                QuizOption(text: "Judicial approval before lawmaking"),
                QuizOption(text: "Unanimous parliamentary vote")
            ],
            correctOptionIndex: 0,
            whyRightText: "Although the Indian Constitution uses 'procedure established by law', the Court effectively imported the American doctrine of 'Due Process of Law' into Article 21.",
            keyTakeawayText: "Procedural due process is an essential requirement under Article 21."
        )
    ]
    
    private var totalQuestions: Int { questions.count }
    private var progress: Double { Double(currentQuestionIndex + 1) / Double(totalQuestions) }
    
    var body: some View {
        ZStack {
            Color(red: 0.95, green: 0.93, blue: 0.88)
                .ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Top Navigation Bar
                HStack {
                    Button(action: {
                        dismiss()
                    }) {
                        Image(systemName: "xmark")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(Color(red: 0.1, green: 0.1, blue: 0.1))
                            .frame(width: 36, height: 36)
                    }
                    
                    Spacer()
                    
                    Text("Question \(currentQuestionIndex + 1) of \(totalQuestions)")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(Color(red: 0.1, green: 0.1, blue: 0.1))
                    
                    Spacer()
                    
                    Button(action: {}) {
                        Image(systemName: "ellipsis")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(Color(red: 0.1, green: 0.1, blue: 0.1))
                            .frame(width: 36, height: 36)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 16)
                
                // Progress Bar
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Color.gray.opacity(0.18))
                            .frame(height: 5)
                        
                        Capsule()
                            .fill(Color(red: 0.15, green: 0.65, blue: 0.55))
                            .frame(width: geo.size.width * progress, height: 5)
                    }
                }
                .frame(height: 5)
                .padding(.horizontal, 20)
                .padding(.bottom, 20)
                
                ScrollView(showsIndicators: false) {
                    let currentQuestion = questions[currentQuestionIndex]
                    
                    VStack(alignment: .leading, spacing: 16) {
                        // Category Label
                        Text(currentQuestion.category)
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(Color.gray.opacity(0.8))
                            .tracking(1.2)
                        
                        // Question Statement
                        Text(currentQuestion.questionText)
                            .font(.system(size: 22, weight: .bold))
                            .foregroundColor(Color(red: 0.1, green: 0.1, blue: 0.1))
                            .lineSpacing(4)
                        
                        // Subtle Hint Pill & Expandable Box
                        VStack(alignment: .leading, spacing: 8) {
                            Button(action: {
                                withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                    showHint.toggle()
                                }
                            }) {
                                HStack(spacing: 6) {
                                    Image(systemName: "lightbulb.fill")
                                        .font(.system(size: 12))
                                        .foregroundColor(showHint ? .orange : Color.gray.opacity(0.6))
                                    
                                    Text(showHint ? "Hide hint" : "Need a hint?")
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundColor(showHint ? Color(red: 0.15, green: 0.2, blue: 0.25) : Color.gray.opacity(0.7))
                                    
                                    Image(systemName: showHint ? "chevron.up" : "chevron.down")
                                        .font(.system(size: 10, weight: .semibold))
                                        .foregroundColor(Color.gray.opacity(0.5))
                                }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(Color.white.opacity(0.7))
                                .cornerRadius(14)
                            }
                            
                            if showHint {
                                HStack(spacing: 8) {
                                    Rectangle()
                                        .fill(Color.orange)
                                        .frame(width: 3)
                                        .cornerRadius(1.5)
                                    
                                    Text(currentQuestion.hintText)
                                        .font(.system(size: 13, weight: .regular, design: .serif))
                                        .foregroundColor(Color(red: 0.25, green: 0.25, blue: 0.25))
                                        .italic()
                                        .lineSpacing(2)
                                }
                                .padding(12)
                                .background(Color(red: 0.92, green: 0.89, blue: 0.83).opacity(0.6))
                                .cornerRadius(10)
                                .transition(.opacity.combined(with: .move(edge: .top)))
                            }
                        }
                        .padding(.bottom, 6)
                        
                        // Options List
                        VStack(spacing: 12) {
                            ForEach(Array(currentQuestion.options.enumerated()), id: \.element.id) { index, option in
                                let isSelected = (selectedOptionIndex == index)
                                
                                Button(action: {
                                    withAnimation(.spring(response: 0.25, dampingFraction: 0.7)) {
                                        selectedOptionIndex = index
                                    }
                                }) {
                                    HStack(spacing: 14) {
                                        ZStack {
                                            Circle()
                                                .stroke(isSelected ? Color(red: 0.15, green: 0.65, blue: 0.55) : Color.gray.opacity(0.35), lineWidth: 2)
                                                .frame(width: 24, height: 24)
                                            
                                            if isSelected {
                                                Circle()
                                                    .fill(Color(red: 0.15, green: 0.65, blue: 0.55))
                                                    .frame(width: 14, height: 14)
                                            }
                                        }
                                        
                                        Text(option.text)
                                            .font(.system(size: 15, weight: isSelected ? .bold : .medium))
                                            .foregroundColor(Color(red: 0.1, green: 0.1, blue: 0.1))
                                            .multilineTextAlignment(.leading)
                                        
                                        Spacer()
                                    }
                                    .padding(.horizontal, 16)
                                    .padding(.vertical, 16)
                                    .background(Color.white)
                                    .cornerRadius(16)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 16)
                                            .stroke(
                                                isSelected ? Color(red: 0.15, green: 0.65, blue: 0.55) : Color.clear,
                                                lineWidth: 2
                                            )
                                    )
                                    .shadow(color: Color.black.opacity(0.02), radius: 4, x: 0, y: 2)
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 24)
                }
                
                // Bottom Submit Button
                Button(action: {
                    navigateToFeedback = true
                }) {
                    Text("Submit answer")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                        .background(selectedOptionIndex != nil ? Color.black : Color.black.opacity(0.3))
                        .cornerRadius(26)
                }
                .disabled(selectedOptionIndex == nil)
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 12)
            }
        }
        .navigationBarHidden(true)
        .navigationDestination(isPresented: $navigateToFeedback) {
            let currentQuestion = questions[currentQuestionIndex]
            
            AnswerFeedbackView(
                isCorrect: selectedOptionIndex == currentQuestion.correctOptionIndex,
                isLastQuestion: currentQuestionIndex == totalQuestions - 1,
                whyRightText: currentQuestion.whyRightText,
                keyTakeawayText: currentQuestion.keyTakeawayText,
                onNext: {
                    if currentQuestionIndex < totalQuestions - 1 {
                        currentQuestionIndex += 1
                        selectedOptionIndex = nil
                        showHint = false
                    } else {
                        dismiss()
                    }
                }
            )
        }
    }
}

#Preview {
    QuizQuestionsView()
}
