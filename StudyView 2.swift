//
//  StudyView.swift
//  com.srmist.casewise
//
//  Created by user@21 on 25/10/26.
//

import Foundation
import SwiftUI

struct StudySubjectItem: Identifiable {
    let id = UUID()
    let title: String
    let topicCount: Int
    let caseCount: Int
}

struct StudyView: View {
    @State private var searchText = ""
    @State private var navigateToTopicDetail = false
    @State private var navigateToSyllabusUpload = false
    @State private var navigateToStudyPlanner = false
    @State private var navigateToCriticalQuiz = false
    
    let subjects: [StudySubjectItem] = [
        StudySubjectItem(title: "Constitutional Law", topicCount: 12, caseCount: 48),
        StudySubjectItem(title: "Administrative Law", topicCount: 9, caseCount: 32),
        StudySubjectItem(title: "Contract Law", topicCount: 14, caseCount: 55)
    ]
    
    private var filteredSubjects: [StudySubjectItem] {
        if searchText.isEmpty {
            return subjects
        } else {
            return subjects.filter {
                $0.title.localizedCaseInsensitiveContains(searchText)
            }
        }
    }
    
    var body: some View {
        ZStack {
            Color(red: 0.95, green: 0.93, blue: 0.88)
                .ignoresSafeArea()
            
            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 20) {
                    
                    // Header
                    HStack(alignment: .center) {
                        Text("Study")
                            .font(.system(size: 32, weight: .bold, design: .serif))
                            .foregroundColor(Color(red: 0.1, green: 0.1, blue: 0.1))
                        
                        Spacer()
                        
                        Button(action: {
                            navigateToSyllabusUpload = true
                        }) {
                            ZStack {
                                Circle()
                                    .fill(Color.white.opacity(0.65))
                                    .frame(width: 44, height: 44)
                                
                                Image(systemName: "camera")
                                    .font(.system(size: 19, weight: .medium))
                                    .foregroundColor(Color(red: 0.15, green: 0.55, blue: 0.98))
                            }
                        }
                    }
                    .padding(.top, 12)
                    
                    // Search Bar
                    HStack(spacing: 10) {
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundColor(Color.gray.opacity(0.7))
                        
                        TextField("Search topics, cases, keywords...", text: $searchText)
                            .font(.system(size: 14))
                            .foregroundColor(Color(red: 0.1, green: 0.1, blue: 0.1))
                        
                        if !searchText.isEmpty {
                            Button(action: {
                                searchText = ""
                            }) {
                                Image(systemName: "xmark.circle.fill")
                                    .font(.system(size: 16))
                                    .foregroundColor(Color.gray.opacity(0.6))
                            }
                        }
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 12)
                    .background(Color(red: 0.91, green: 0.88, blue: 0.82))
                    .cornerRadius(22)
                    
                    // Quick Action Cards
                    HStack(spacing: 12) {
                        // 1. Study Planner Card
                        Button(action: {
                            navigateToStudyPlanner = true
                        }) {
                            HStack(alignment: .top) {
                                VStack(alignment: .leading, spacing: 12) {
                                    Image(systemName: "brain.head.profile")
                                        .font(.system(size: 20))
                                        .foregroundColor(Color(red: 0.1, green: 0.1, blue: 0.1))
                                    
                                    Text("Study\nPlanner")
                                        .font(.system(size: 14, weight: .bold))
                                        .foregroundColor(Color(red: 0.1, green: 0.1, blue: 0.1))
                                        .multilineTextAlignment(.leading)
                                        .lineSpacing(2)
                                }
                                
                                Spacer()
                                
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundColor(Color.gray.opacity(0.4))
                            }
                            .padding(16)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color(red: 0.91, green: 0.88, blue: 0.82).opacity(0.8))
                            .cornerRadius(18)
                        }
                        
                        // 2. Critical Thinking Quiz Card
                        Button(action: {
                            navigateToCriticalQuiz = true
                        }) {
                            HStack(alignment: .top) {
                                VStack(alignment: .leading, spacing: 12) {
                                    Image(systemName: "lightbulb")
                                        .font(.system(size: 20))
                                        .foregroundColor(Color(red: 0.1, green: 0.1, blue: 0.1))
                                    
                                    Text("Critical\nThinking Quiz")
                                        .font(.system(size: 14, weight: .bold))
                                        .foregroundColor(Color(red: 0.1, green: 0.1, blue: 0.1))
                                        .multilineTextAlignment(.leading)
                                        .lineSpacing(2)
                                }
                                
                                Spacer()
                                
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundColor(Color.gray.opacity(0.4))
                            }
                            .padding(16)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color(red: 0.91, green: 0.88, blue: 0.82).opacity(0.8))
                            .cornerRadius(18)
                        }
                    }
                    
                    // Your Subjects Section
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("Your Subjects")
                                .font(.system(size: 18, weight: .bold))
                                .foregroundColor(Color(red: 0.1, green: 0.1, blue: 0.1))
                            
                            Spacer()
                            
                            Button(action: {}) {
                                HStack(spacing: 2) {
                                    Image(systemName: "chevron.right")
                                        .font(.system(size: 11, weight: .bold))
                                    Text("View All")
                                        .font(.system(size: 13, weight: .semibold))
                                }
                                .foregroundColor(Color(red: 0.15, green: 0.55, blue: 0.98))
                            }
                        }
                        
                        VStack(spacing: 12) {
                            ForEach(filteredSubjects) { subject in
                                Button(action: {
                                    navigateToTopicDetail = true
                                }) {
                                    HStack {
                                        VStack(alignment: .leading, spacing: 4) {
                                            Text(subject.title)
                                                .font(.system(size: 16, weight: .bold))
                                                .foregroundColor(Color(red: 0.1, green: 0.1, blue: 0.1))
                                            
                                            Text("\(subject.topicCount) topics · \(subject.caseCount) cases")
                                                .font(.system(size: 13, weight: .medium))
                                                .foregroundColor(Color.gray.opacity(0.7))
                                        }
                                        
                                        Spacer()
                                        
                                        Image(systemName: "chevron.right")
                                            .font(.system(size: 13, weight: .semibold))
                                            .foregroundColor(Color.gray.opacity(0.4))
                                    }
                                    .padding(18)
                                    .background(Color.white)
                                    .cornerRadius(18)
                                    .shadow(color: Color.black.opacity(0.02), radius: 6, x: 0, y: 2)
                                }
                            }
                        }
                    }
                    .padding(.top, 4)
                    
                    // Continue Learning Section
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("Continue Learning")
                                .font(.system(size: 18, weight: .bold))
                                .foregroundColor(Color(red: 0.1, green: 0.1, blue: 0.1))
                            
                            Spacer()
                            
                            Button(action: {}) {
                                HStack(spacing: 2) {
                                    Image(systemName: "chevron.right")
                                        .font(.system(size: 11, weight: .bold))
                                    Text("View All")
                                        .font(.system(size: 13, weight: .semibold))
                                }
                                .foregroundColor(Color(red: 0.15, green: 0.55, blue: 0.98))
                            }
                        }
                        
                        Button(action: {
                            navigateToTopicDetail = true
                        }) {
                            HStack(spacing: 14) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 12)
                                        .fill(Color(red: 0.91, green: 0.88, blue: 0.82))
                                        .frame(width: 48, height: 48)
                                    
                                    Image(systemName: "doc.text")
                                        .font(.system(size: 20))
                                        .foregroundColor(Color.black.opacity(0.7))
                                }
                                
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("LAST STUDIED")
                                        .font(.system(size: 9, weight: .bold))
                                        .foregroundColor(Color.gray.opacity(0.7))
                                        .tracking(0.8)
                                    
                                    Text("Fundamental Rights")
                                        .font(.system(size: 15, weight: .bold))
                                        .foregroundColor(Color(red: 0.1, green: 0.1, blue: 0.1))
                                    
                                    HStack(spacing: 8) {
                                        GeometryReader { geo in
                                            ZStack(alignment: .leading) {
                                                Capsule()
                                                    .fill(Color.gray.opacity(0.2))
                                                    .frame(height: 4)
                                                
                                                Capsule()
                                                    .fill(Color.black)
                                                    .frame(width: geo.size.width * 0.75, height: 4)
                                            }
                                        }
                                        .frame(height: 4)
                                        
                                        Text("75%")
                                            .font(.system(size: 10, weight: .semibold))
                                            .foregroundColor(Color.gray.opacity(0.7))
                                    }
                                    
                                    Text("Article 14 - Equality before law")
                                        .font(.system(size: 11, weight: .regular))
                                        .foregroundColor(Color.gray.opacity(0.65))
                                }
                                
                                Spacer()
                                
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundColor(Color.gray.opacity(0.4))
                            }
                            .padding(14)
                            .background(Color.white.opacity(0.7))
                            .cornerRadius(18)
                        }
                    }
                    .padding(.top, 4)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 120)
            }
        }
        .navigationBarHidden(true)
        .navigationDestination(isPresented: $navigateToTopicDetail) {
            TopicDetailView()
        }
        .navigationDestination(isPresented: $navigateToSyllabusUpload) {
            SyllabusUploadView(origin: .studyTab)
        }
        .navigationDestination(isPresented: $navigateToStudyPlanner) {
            StudyPlannerView()
        }
        .navigationDestination(isPresented: $navigateToCriticalQuiz) {
            CriticalThinkingQuizView()
        }
    }
}

#Preview {
    NavigationStack {
        StudyView()
    }
}
