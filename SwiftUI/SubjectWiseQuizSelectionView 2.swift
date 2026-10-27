//
//  SubjectWiseQuizSelectionView.swift
//  com.srmist.casewise
//
//  Created by user@21 on 25/10/26.
//

import Foundation
import SwiftUI

struct QuizSubjectTopic: Identifiable {
    let id = UUID()
    let title: String
    let questionCount: Int
    let estimatedMinutes: Int
    let difficulty: String
}

struct QuizSubjectCategory: Identifiable {
    let id = UUID()
    let name: String
    let iconName: String
    let totalQuestions: Int
    let topics: [QuizSubjectTopic]
}

struct SubjectWiseQuizSelectionView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var expandedCategoryId: UUID? = nil
    @State private var selectedTopicId: UUID? = nil
    @State private var selectedQuestionCount = 10
    @State private var navigateToQuiz = false
    
    let categories: [QuizSubjectCategory] = [
        QuizSubjectCategory(
            name: "Constitutional Law",
            iconName: "building.columns.fill",
            totalQuestions: 48,
            topics: [
                QuizSubjectTopic(title: "Fundamental Rights & Article 14-21", questionCount: 15, estimatedMinutes: 20, difficulty: "Hard"),
                QuizSubjectTopic(title: "Directive Principles & State Policy", questionCount: 12, estimatedMinutes: 15, difficulty: "Medium"),
                QuizSubjectTopic(title: "Emergency Provisions & Amendments", questionCount: 10, estimatedMinutes: 12, difficulty: "Hard")
            ]
        ),
        QuizSubjectCategory(
            name: "Criminal Procedure Code",
            iconName: "shield.checkered",
            totalQuestions: 32,
            topics: [
                QuizSubjectTopic(title: "Arrest & Bailable Offences", questionCount: 10, estimatedMinutes: 12, difficulty: "Medium"),
                QuizSubjectTopic(title: "FIR & Investigation Powers", questionCount: 12, estimatedMinutes: 15, difficulty: "Hard")
            ]
        ),
        QuizSubjectCategory(
            name: "Contract & Property Law",
            iconName: "doc.plaintext.fill",
            totalQuestions: 40,
            topics: [
                QuizSubjectTopic(title: "Offer, Acceptance & Consideration", questionCount: 14, estimatedMinutes: 18, difficulty: "Medium"),
                QuizSubjectTopic(title: "Transfer of Property Act §54", questionCount: 10, estimatedMinutes: 12, difficulty: "Hard")
            ]
        )
    ]
    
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
                    
                    Text("Select Subject")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundColor(Color(red: 0.1, green: 0.1, blue: 0.1))
                    
                    Spacer()
                    
                    Image(systemName: "chevron.left")
                        .font(.system(size: 18))
                        .opacity(0)
                        .frame(width: 38, height: 38)
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 12)
                
                ScrollView(.vertical, showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 20) {
                        
                        // Header
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Subject-Wise Practice")
                                .font(.system(size: 28, weight: .bold, design: .serif))
                                .foregroundColor(Color(red: 0.1, green: 0.1, blue: 0.1))
                            
                            Text("Target specific legal domains to strengthen weak conceptual areas.")
                                .font(.system(size: 13, weight: .regular))
                                .foregroundColor(Color.gray.opacity(0.75))
                                .lineSpacing(2)
                        }
                        
                        // Question Count Selector
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Questions per session")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundColor(Color.gray.opacity(0.8))
                                .tracking(0.5)
                            
                            HStack(spacing: 12) {
                                ForEach([10, 12, 15], id: \.self) { count in
                                    let isSelected = selectedQuestionCount == count
                                    
                                    Button(action: {
                                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                            selectedQuestionCount = count
                                        }
                                    }) {
                                        HStack(spacing: 6) {
                                            Text("\(count)")
                                                .font(.system(size: 14, weight: .bold))
                                            Text("Questions")
                                                .font(.system(size: 12, weight: .medium))
                                        }
                                        .foregroundColor(isSelected ? .white : Color(red: 0.1, green: 0.1, blue: 0.1))
                                        .frame(maxWidth: .infinity)
                                        .frame(height: 40)
                                        .background(isSelected ? Color.black : Color.white)
                                        .cornerRadius(12)
                                        .shadow(color: Color.black.opacity(0.02), radius: 4, x: 0, y: 2)
                                    }
                                }
                            }
                        }
                        
                        // Subject Category Cards
                        VStack(spacing: 14) {
                            ForEach(categories) { category in
                                let isExpanded = expandedCategoryId == category.id
                                
                                VStack(spacing: 0) {
                                    // Main Category Header Button
                                    Button(action: {
                                        withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) {
                                            expandedCategoryId = isExpanded ? nil : category.id
                                        }
                                    }) {
                                        HStack(spacing: 14) {
                                            ZStack {
                                                Circle()
                                                    .fill(Color(red: 0.15, green: 0.55, blue: 0.98).opacity(0.12))
                                                    .frame(width: 42, height: 42)
                                                
                                                Image(systemName: category.iconName)
                                                    .font(.system(size: 18))
                                                    .foregroundColor(Color(red: 0.15, green: 0.55, blue: 0.98))
                                            }
                                            
                                            VStack(alignment: .leading, spacing: 3) {
                                                Text(category.name)
                                                    .font(.system(size: 16, weight: .bold))
                                                    .foregroundColor(Color(red: 0.1, green: 0.1, blue: 0.1))
                                                
                                                Text("\(category.totalQuestions) practice questions available")
                                                    .font(.system(size: 12, weight: .medium))
                                                    .foregroundColor(Color.gray.opacity(0.7))
                                            }
                                            
                                            Spacer()
                                            
                                            Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                                                .font(.system(size: 13, weight: .bold))
                                                .foregroundColor(Color.gray.opacity(0.5))
                                        }
                                        .padding(16)
                                        .background(Color.white)
                                        .cornerRadius(18)
                                        .shadow(color: Color.black.opacity(0.02), radius: 6, x: 0, y: 2)
                                    }
                                    
                                    // Expanded Topic Accordion Items
                                    if isExpanded {
                                        VStack(spacing: 8) {
                                            ForEach(category.topics) { topic in
                                                let isTopicSelected = selectedTopicId == topic.id
                                                
                                                Button(action: {
                                                    withAnimation(.easeInOut(duration: 0.2)) {
                                                        selectedTopicId = topic.id
                                                    }
                                                }) {
                                                    HStack(spacing: 12) {
                                                        ZStack {
                                                            Circle()
                                                                .stroke(isTopicSelected ? Color.black : Color.gray.opacity(0.4), lineWidth: 1.5)
                                                                .frame(width: 20, height: 20)
                                                            
                                                            if isTopicSelected {
                                                                Circle()
                                                                    .fill(Color.black)
                                                                    .frame(width: 10, height: 10)
                                                            }
                                                        }
                                                        
                                                        VStack(alignment: .leading, spacing: 2) {
                                                            Text(topic.title)
                                                                .font(.system(size: 13, weight: .semibold))
                                                                .foregroundColor(Color(red: 0.1, green: 0.1, blue: 0.1))
                                                                .multilineTextAlignment(.leading)
                                                            
                                                            HStack(spacing: 8) {
                                                                Text("⏱ \(topic.estimatedMinutes) min")
                                                                Text("·")
                                                                Text(topic.difficulty)
                                                                    .foregroundColor(topic.difficulty == "Hard" ? Color.red.opacity(0.75) : Color.orange)
                                                            }
                                                            .font(.system(size: 11, weight: .medium))
                                                            .foregroundColor(Color.gray.opacity(0.65))
                                                        }
                                                        
                                                        Spacer()
                                                    }
                                                    .padding(14)
                                                    .background(isTopicSelected ? Color(red: 0.92, green: 0.89, blue: 0.83) : Color.white.opacity(0.8))
                                                    .cornerRadius(14)
                                                    .overlay(
                                                        RoundedRectangle(cornerRadius: 14)
                                                            .stroke(isTopicSelected ? Color.black.opacity(0.2) : Color.clear, lineWidth: 1)
                                                    )
                                                }
                                            }
                                        }
                                        .padding(.horizontal, 10)
                                        .padding(.top, 8)
                                    }
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 100)
                }
                
                // Bottom Launch Quiz Button
                Button(action: {
                    navigateToQuiz = true
                }) {
                    HStack(spacing: 8) {
                        Image(systemName: "play.fill")
                            .font(.system(size: 12))
                        
                        Text("Start Subject Quiz")
                            .font(.system(size: 16, weight: .semibold))
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 52)
                    .background(selectedTopicId == nil ? Color.gray.opacity(0.5) : Color.black)
                    .cornerRadius(26)
                }
                .disabled(selectedTopicId == nil)
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 12)
            }
        }
        .navigationBarHidden(true)
        .navigationDestination(isPresented: $navigateToQuiz) {
            CriticalThinkingQuizView()
        }
    }
}

#Preview {
    SubjectWiseQuizSelectionView()
}
