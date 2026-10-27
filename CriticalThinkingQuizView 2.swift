//
//  CriticalThinkingQuizView.swift
//  com.srmist.casewise
//
//  Created by user@21 on 25/10/26.
//

import Foundation
import SwiftUI

struct CriticalQuizQuestion: Identifiable {
    let id = UUID()
    let questionText: String
    let options: [String]
    let correctAnswerIndex: Int
    let hintText: String
}

struct CriticalThinkingQuizView: View {
    @Environment(\.dismiss) private var dismiss
    
    @State private var selectedQuizType = "Random"
    @State private var questionCount = 10
    @State private var currentQuestionIndex = 0
    @State private var selectedOptionIndex: Int? = nil
    @State private var isBookmarked = false
    @State private var showHintSheet = false
    @State private var showReportAlert = false
    @State private var navigateToSubjectSelection = false
    
    let quizTypes = ["Random", "Subject wise"]
    let questionCountOptions = [10, 12, 15]
    
    let sampleQuestions: [CriticalQuizQuestion] = [
        CriticalQuizQuestion(
            questionText: "A law passed by a State legislature is in conflict with a Central law on the same subject. The President has withheld assent to the State law. What is the legal position of the State law?",
            options: [
                "It becomes void from the date of enactment.",
                "It is valid within the State unless overridden by a subsequent Central law.",
                "It has no legal effect as it did not receive assent.",
                "It is valid only if ratified by Parliament."
            ],
            correctAnswerIndex: 2,
            hintText: "Consider Article 200 and Article 254 of the Constitution regarding presidential assent and repugnancy."
        ),
        CriticalQuizQuestion(
            questionText: "Under the Doctrine of Severability, if an unconstitutional provision of a statute cannot be separated from the valid parts, what happens to the entire statute?",
            options: [
                "The entire statute becomes void.",
                "Only the unconstitutional section is struck down.",
                "The statute remains valid until amended by Parliament.",
                "The Supreme Court rewrites the unconstitutional section."
            ],
            correctAnswerIndex: 0,
            hintText: "Reflect on Article 13 and whether the remaining statutory provisions can stand independently."
        )
    ]
    
    private var currentQuestion: CriticalQuizQuestion {
        sampleQuestions[currentQuestionIndex % sampleQuestions.count]
    }
    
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
                        Image(systemName: "chevron.left")
                            .font(.system(size: 18, weight: .medium))
                            .foregroundColor(Color(red: 0.15, green: 0.55, blue: 0.98))
                            .frame(width: 38, height: 38)
                            .background(Color.black.opacity(0.04))
                            .clipShape(Circle())
                    }
                    
                    Spacer()
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 8)
                
                ScrollView(.vertical, showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 20) {
                        
                        // Header Title
                        Text("Critical Thinking Questions")
                            .font(.system(size: 28, weight: .bold, design: .serif))
                            .foregroundColor(Color(red: 0.1, green: 0.1, blue: 0.1))
                        
                        // Quiz Type Toggle (Random vs Subject wise)
                        HStack(spacing: 0) {
                            ForEach(quizTypes, id: \.self) { type in
                                let isSelected = selectedQuizType == type
                                
                                Button(action: {
                                    if type == "Subject wise" {
                                        selectedQuizType = "Random"
                                        navigateToSubjectSelection = true
                                    } else {
                                        withAnimation(.spring(response: 0.3, dampingFraction: 0.75)) {
                                            selectedQuizType = type
                                        }
                                    }
                                }) {
                                    Text(type)
                                        .font(.system(size: 14, weight: .bold))
                                        .foregroundColor(isSelected ? .white : Color(red: 0.1, green: 0.1, blue: 0.1))
                                        .frame(maxWidth: .infinity)
                                        .frame(height: 38)
                                        .background(isSelected ? Color.black : Color.clear)
                                        .cornerRadius(18)
                                }
                            }
                        }
                        .padding(4)
                        .background(Color(red: 0.9, green: 0.87, blue: 0.81))
                        .cornerRadius(22)
                        
                        // Number of Questions Picker
                        HStack {
                            Text("Number of questions")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundColor(Color(red: 0.1, green: 0.1, blue: 0.1))
                            
                            Spacer()
                            
                            HStack(spacing: 12) {
                                ForEach(questionCountOptions, id: \.self) { count in
                                    let isSelected = questionCount == count
                                    
                                    Button(action: {
                                        withAnimation {
                                            questionCount = count
                                        }
                                    }) {
                                        Text("\(count)")
                                            .font(.system(size: 13, weight: .bold))
                                            .foregroundColor(isSelected ? .white : Color(red: 0.1, green: 0.1, blue: 0.1))
                                            .frame(width: 36, height: 36)
                                            .background(isSelected ? Color.black : Color.clear)
                                            .clipShape(Circle())
                                    }
                                }
                            }
                        }
                        
                        // Main Question Card Container
                        VStack(alignment: .leading, spacing: 16) {
                            // Card Header: Question Number & Bookmark
                            HStack {
                                Text("Question \(currentQuestionIndex + 1) of \(questionCount)")
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundColor(Color.gray.opacity(0.7))
                                
                                Spacer()
                                
                                Button(action: {
                                    withAnimation {
                                        isBookmarked.toggle()
                                    }
                                }) {
                                    Image(systemName: isBookmarked ? "bookmark.fill" : "bookmark")
                                        .font(.system(size: 18))
                                        .foregroundColor(isBookmarked ? Color(red: 0.15, green: 0.55, blue: 0.98) : Color.black.opacity(0.7))
                                }
                            }
                            
                            // Question Statement Text
                            Text(currentQuestion.questionText)
                                .font(.system(size: 15, weight: .bold))
                                .foregroundColor(Color(red: 0.1, green: 0.1, blue: 0.1))
                                .lineSpacing(3)
                            
                            // Answer Options List
                            VStack(spacing: 10) {
                                ForEach(Array(currentQuestion.options.enumerated()), id: \.offset) { index, optionText in
                                    let isSelected = selectedOptionIndex == index
                                    
                                    Button(action: {
                                        withAnimation(.easeInOut(duration: 0.2)) {
                                            selectedOptionIndex = index
                                        }
                                    }) {
                                        HStack(alignment: .top, spacing: 12) {
                                            ZStack {
                                                Circle()
                                                    .stroke(isSelected ? Color.black : Color.gray.opacity(0.4), lineWidth: 1.5)
                                                    .frame(width: 20, height: 20)
                                                
                                                if isSelected {
                                                    Circle()
                                                        .fill(Color.black)
                                                        .frame(width: 10, height: 10)
                                                }
                                            }
                                            .padding(.top, 2)
                                            
                                            Text(optionText)
                                                .font(.system(size: 13, weight: .medium))
                                                .foregroundColor(Color(red: 0.15, green: 0.15, blue: 0.15))
                                                .multilineTextAlignment(.leading)
                                                .lineSpacing(2)
                                            
                                            Spacer()
                                        }
                                        .padding(14)
                                        .background(Color.white)
                                        .cornerRadius(14)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 14)
                                                .stroke(isSelected ? Color.black.opacity(0.3) : Color.gray.opacity(0.18), lineWidth: 1)
                                        )
                                    }
                                }
                            }
                            .padding(.top, 4)
                            
                            // Hint & Report Bar
                            HStack {
                                Button(action: {
                                    showHintSheet = true
                                }) {
                                    HStack(spacing: 6) {
                                        Image(systemName: "lightbulb")
                                            .font(.system(size: 14))
                                        Text("Hint")
                                            .font(.system(size: 14, weight: .medium))
                                    }
                                    .foregroundColor(Color(red: 0.1, green: 0.1, blue: 0.1))
                                }
                                
                                Spacer()
                                
                                Button(action: {
                                    showReportAlert = true
                                }) {
                                    HStack(spacing: 6) {
                                        Image(systemName: "flag")
                                            .font(.system(size: 13))
                                        Text("Report")
                                            .font(.system(size: 14, weight: .medium))
                                    }
                                    .foregroundColor(Color(red: 0.1, green: 0.1, blue: 0.1))
                                }
                            }
                            .padding(.top, 8)
                        }
                        .padding(20)
                        .background(Color.white.opacity(0.7))
                        .cornerRadius(22)
                        
                        // Previous & Next Navigation Buttons
                        HStack(spacing: 12) {
                            Button(action: {
                                if currentQuestionIndex > 0 {
                                    currentQuestionIndex -= 1
                                    selectedOptionIndex = nil
                                }
                            }) {
                                HStack(spacing: 6) {
                                    Image(systemName: "chevron.left")
                                        .font(.system(size: 12, weight: .bold))
                                    Text("Previous")
                                        .font(.system(size: 15, weight: .semibold))
                                }
                                .foregroundColor(Color(red: 0.1, green: 0.1, blue: 0.1))
                                .frame(maxWidth: .infinity)
                                .frame(height: 52)
                                .background(Color.white)
                                .cornerRadius(26)
                            }
                            .disabled(currentQuestionIndex == 0)
                            .opacity(currentQuestionIndex == 0 ? 0.5 : 1.0)
                            
                            Button(action: {
                                if currentQuestionIndex < questionCount - 1 {
                                    currentQuestionIndex += 1
                                    selectedOptionIndex = nil
                                }
                            }) {
                                HStack(spacing: 6) {
                                    Text("Next")
                                        .font(.system(size: 15, weight: .semibold))
                                    Image(systemName: "chevron.right")
                                        .font(.system(size: 12, weight: .bold))
                                }
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .frame(height: 52)
                                .background(Color.black)
                                .cornerRadius(26)
                            }
                        }
                        
                        // Generate New Set Button
                        Button(action: {
                            withAnimation {
                                currentQuestionIndex = 0
                                selectedOptionIndex = nil
                            }
                        }) {
                            HStack(spacing: 8) {
                                Image(systemName: "arrow.clockwise")
                                    .font(.system(size: 14, weight: .semibold))
                                
                                Text("Generate new set of questions")
                                    .font(.system(size: 14, weight: .semibold))
                            }
                            .foregroundColor(Color(red: 0.1, green: 0.1, blue: 0.1))
                            .frame(maxWidth: .infinity)
                            .frame(height: 48)
                            .background(Color(red: 0.91, green: 0.88, blue: 0.82))
                            .cornerRadius(24)
                            .overlay(
                                RoundedRectangle(cornerRadius: 24)
                                    .stroke(Color.gray.opacity(0.25), lineWidth: 1)
                            )
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 120)
                }
            }
        }
        .navigationBarHidden(true)
        .navigationDestination(isPresented: $navigateToSubjectSelection) {
            SubjectWiseQuizSelectionView()
        }
        .sheet(isPresented: $showHintSheet) {
            ZStack {
                Color(red: 0.95, green: 0.93, blue: 0.88)
                    .ignoresSafeArea()
                
                VStack(alignment: .leading, spacing: 16) {
                    Capsule()
                        .fill(Color.gray.opacity(0.35))
                        .frame(width: 38, height: 5)
                        .frame(maxWidth: .infinity)
                        .padding(.top, 12)
                    
                    HStack(spacing: 8) {
                        Image(systemName: "lightbulb.fill")
                            .foregroundColor(.orange)
                            .font(.system(size: 20))
                        
                        Text("Question Hint")
                            .font(.system(size: 20, weight: .bold))
                            .foregroundColor(Color(red: 0.1, green: 0.1, blue: 0.1))
                    }
                    
                    Text(currentQuestion.hintText)
                        .font(.system(size: 15, weight: .regular))
                        .foregroundColor(Color(red: 0.15, green: 0.15, blue: 0.15))
                        .lineSpacing(3)
                        .padding(16)
                        .background(Color.white)
                        .cornerRadius(16)
                    
                    Spacer()
                }
                .padding(.horizontal, 24)
            }
            .presentationDetents([.height(240)])
            .presentationCornerRadius(32)
        }
        .alert("Report Question", isPresented: $showReportAlert) {
            Button("Cancel", role: .cancel) { }
            Button("Submit", role: .destructive) { }
        } message: {
            Text("Would you like to report an error or issue with Question \(currentQuestionIndex + 1)?")
        }
    }
}

#Preview {
    CriticalThinkingQuizView()
}
