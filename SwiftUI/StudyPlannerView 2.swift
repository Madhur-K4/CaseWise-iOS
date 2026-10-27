//
//  StudyPlannerView.swift
//  com.srmist.casewise
//
//  Created by user@21 on 25/10/26.
//

import Foundation
import SwiftUI

struct StudyPlanTask: Identifiable {
    let id = UUID()
    let title: String
    let duration: String
    let iconName: String
    let isCompleted: Bool
    let isActive: Bool
}

struct StudyPlannerView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var navigateToTopic = false
    
    let needsPracticeTags = ["Fundamental Rights", "Criminal Procedure", "Evidence", "Property Law"]
    let interestTags = ["Constitutional Law", "Judicial Review", "Landmark Cases", "Cyber Law"]
    
    let todaysTasks: [StudyPlanTask] = [
        StudyPlanTask(title: "Read: Fundamental Rights (Art. 14–21)", duration: "45 min", iconName: "book.fill", isCompleted: true, isActive: false),
        StudyPlanTask(title: "Case Study: Maneka Gandhi v. Union of India", duration: "30 min", iconName: "doc.text.fill", isCompleted: false, isActive: true),
        StudyPlanTask(title: "Quiz: Right to Equality", duration: "20 min", iconName: "questionmark.circle.fill", isCompleted: false, isActive: false)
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
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 8)
                
                ScrollView(.vertical, showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 22) {
                        
                        // Header Title
                        Text("Your Study Plan")
                            .font(.system(size: 30, weight: .bold, design: .serif))
                            .foregroundColor(Color(red: 0.1, green: 0.1, blue: 0.1))
                        
                        // Weekly Goal Card
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("Weekly goal")
                                        .font(.system(size: 15, weight: .bold))
                                        .foregroundColor(Color(red: 0.1, green: 0.1, blue: 0.1))
                                    
                                    Text("3 of 5 days")
                                        .font(.system(size: 13, weight: .medium))
                                        .foregroundColor(Color.gray.opacity(0.75))
                                }
                                
                                Spacer()
                                
                                ZStack {
                                    Circle()
                                        .fill(Color.black.opacity(0.06))
                                        .frame(width: 40, height: 40)
                                    
                                    Image(systemName: "checkmark.circle.fill")
                                        .font(.system(size: 20))
                                        .foregroundColor(Color(red: 0.1, green: 0.1, blue: 0.1))
                                }
                            }
                            
                            // Goal Progress Bar
                            GeometryReader { geo in
                                ZStack(alignment: .leading) {
                                    Capsule()
                                        .fill(Color.gray.opacity(0.18))
                                        .frame(height: 6)
                                    
                                    Capsule()
                                        .fill(Color(red: 0.15, green: 0.2, blue: 0.3))
                                        .frame(width: geo.size.width * (3.0 / 5.0), height: 6)
                                }
                            }
                            .frame(height: 6)
                        }
                        .padding(18)
                        .background(Color.white)
                        .cornerRadius(20)
                        .shadow(color: Color.black.opacity(0.02), radius: 6, x: 0, y: 2)
                        
                        // Stat Metric Grid Cards
                        HStack(spacing: 12) {
                            MetricCard(number: "5", label: "Topics this week")
                            MetricCard(number: "12", label: "Case studies")
                            MetricCard(number: "2", label: "Quizzes")
                        }
                        
                        // Focus Areas Section
                        VStack(alignment: .leading, spacing: 14) {
                            Text("Focus areas")
                                .font(.system(size: 18, weight: .bold))
                                .foregroundColor(Color(red: 0.1, green: 0.1, blue: 0.1))
                            
                            // Needs More Practice Box
                            VStack(alignment: .leading, spacing: 10) {
                                HStack(spacing: 6) {
                                    Image(systemName: "arrow.up.right.circle.fill")
                                        .font(.system(size: 16))
                                        .foregroundColor(Color.red.opacity(0.7))
                                    
                                    Text("Needs more practice")
                                        .font(.system(size: 13, weight: .bold))
                                        .foregroundColor(Color(red: 0.1, green: 0.1, blue: 0.1))
                                }
                                
                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 8) {
                                        ForEach(needsPracticeTags, id: \.self) { tag in
                                            Text(tag)
                                                .font(.system(size: 12, weight: .semibold))
                                                .foregroundColor(Color(red: 0.6, green: 0.15, blue: 0.15))
                                                .padding(.horizontal, 12)
                                                .padding(.vertical, 7)
                                                .background(Color.red.opacity(0.08))
                                                .cornerRadius(12)
                                        }
                                    }
                                }
                            }
                            .padding(16)
                            .background(Color.white)
                            .cornerRadius(18)
                            .shadow(color: Color.black.opacity(0.02), radius: 6, x: 0, y: 2)
                            
                            // Your Interests Box
                            VStack(alignment: .leading, spacing: 10) {
                                HStack(spacing: 6) {
                                    Image(systemName: "star.fill")
                                        .font(.system(size: 15))
                                        .foregroundColor(Color(red: 0.15, green: 0.6, blue: 0.4))
                                    
                                    Text("Your interests")
                                        .font(.system(size: 13, weight: .bold))
                                        .foregroundColor(Color(red: 0.1, green: 0.1, blue: 0.1))
                                }
                                
                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 8) {
                                        ForEach(interestTags, id: \.self) { tag in
                                            Text(tag)
                                                .font(.system(size: 12, weight: .semibold))
                                                .foregroundColor(Color(red: 0.15, green: 0.5, blue: 0.35))
                                                .padding(.horizontal, 12)
                                                .padding(.vertical, 7)
                                                .background(Color.green.opacity(0.08))
                                                .cornerRadius(12)
                                        }
                                    }
                                }
                            }
                            .padding(16)
                            .background(Color.white)
                            .cornerRadius(18)
                            .shadow(color: Color.black.opacity(0.02), radius: 6, x: 0, y: 2)
                        }
                        
                        // Today's Plan Section
                        VStack(alignment: .leading, spacing: 14) {
                            HStack {
                                Text("Today's plan")
                                    .font(.system(size: 18, weight: .bold))
                                    .foregroundColor(Color(red: 0.1, green: 0.1, blue: 0.1))
                                
                                Spacer()
                                
                                Text("Day 1 of 5")
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundColor(Color.gray.opacity(0.7))
                            }
                            
                            // Timeline Task Items
                            VStack(spacing: 10) {
                                ForEach(Array(todaysTasks.enumerated()), id: \.element.id) { index, task in
                                    HStack(spacing: 14) {
                                        // Vertical Node
                                        ZStack {
                                            Circle()
                                                .fill(task.isCompleted ? Color.black : (task.isActive ? Color(red: 0.15, green: 0.55, blue: 0.98) : Color.gray.opacity(0.3)))
                                                .frame(width: 10, height: 10)
                                            
                                            if task.isActive {
                                                Circle()
                                                    .stroke(Color(red: 0.15, green: 0.55, blue: 0.98).opacity(0.3), lineWidth: 4)
                                                    .frame(width: 18, height: 18)
                                            }
                                        }
                                        
                                        // Card
                                        HStack(spacing: 12) {
                                            Image(systemName: task.iconName)
                                                .font(.system(size: 16))
                                                .foregroundColor(Color.gray.opacity(0.7))
                                            
                                            VStack(alignment: .leading, spacing: 2) {
                                                Text(task.title)
                                                    .font(.system(size: 14, weight: .bold))
                                                    .foregroundColor(Color(red: 0.1, green: 0.1, blue: 0.1))
                                                    .lineLimit(1)
                                                
                                                Text(task.duration)
                                                    .font(.system(size: 12, weight: .regular))
                                                    .foregroundColor(Color.gray.opacity(0.65))
                                            }
                                            
                                            Spacer()
                                            
                                            Image(systemName: "chevron.right")
                                                .font(.system(size: 12, weight: .semibold))
                                                .foregroundColor(Color.gray.opacity(0.35))
                                        }
                                        .padding(14)
                                        .background(Color.white)
                                        .cornerRadius(16)
                                        .shadow(color: Color.black.opacity(0.02), radius: 4, x: 0, y: 2)
                                    }
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 24)
                }
                
                // Bottom Button
                Button(action: {
                    navigateToTopic = true
                }) {
                    HStack(spacing: 8) {
                        Image(systemName: "play.fill")
                            .font(.system(size: 12))
                        
                        Text("Start today's plan")
                            .font(.system(size: 16, weight: .semibold))
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 52)
                    .background(Color.black)
                    .cornerRadius(26)
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 12)
            }
        }
        .navigationBarHidden(true)
        .navigationDestination(isPresented: $navigateToTopic) {
            TopicDetailView()
        }
    }
}

struct MetricCard: View {
    let number: String
    let label: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(number)
                .font(.system(size: 26, weight: .bold))
                .foregroundColor(Color(red: 0.1, green: 0.1, blue: 0.1))
            
            Text(label)
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(Color.gray.opacity(0.7))
                .lineLimit(1)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white)
        .cornerRadius(18)
        .shadow(color: Color.black.opacity(0.02), radius: 6, x: 0, y: 2)
    }
}

#Preview {
    StudyPlannerView()
}
