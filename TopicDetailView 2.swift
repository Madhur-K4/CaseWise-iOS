//
//  TopicDetailView.swift
//  com.srmist.casewise
//
//  Created by user@21 on 24/10/26.
//

import Foundation
import SwiftUI

struct LandmarkCase: Identifiable {
    let id = UUID()
    let title: String
    let year: String
    let category: String
    var isCompleted: Bool
}

struct TopicDetailView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var isBookmarked = false
    @State private var navigateToCaseStudy = false
    
    @State private var cases: [LandmarkCase] = [
        LandmarkCase(title: "Maneka Gandhi v. Union of India", year: "1978", category: "Key case", isCompleted: true),
        LandmarkCase(title: "A.K. Gopalan v. State of Madras", year: "1950", category: "Foundational", isCompleted: false),
        LandmarkCase(title: "R.C. Cooper v. Union of India", year: "1970", category: "Key case", isCompleted: false),
        LandmarkCase(title: "Minerva Mills v. Union of India", year: "1980", category: "Landmark", isCompleted: false),
        LandmarkCase(title: "Shreya Singhal v. Union of India", year: "2015", category: "Modern", isCompleted: false)
    ]
    
    private var completedCount: Int {
        cases.filter { $0.isCompleted }.count
    }
    
    private var progressFraction: Double {
        cases.isEmpty ? 0 : Double(completedCount) / Double(cases.count)
    }
    
    var body: some View {
        ZStack {
            // Background Color extending into safe areas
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
                    
                    Text("Topics")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundColor(Color(red: 0.1, green: 0.1, blue: 0.1))
                    
                    Spacer()
                    
                    Button(action: {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
                            isBookmarked.toggle()
                        }
                    }) {
                        Image(systemName: isBookmarked ? "bookmark.fill" : "bookmark")
                            .font(.system(size: 18, weight: .medium))
                            .foregroundColor(isBookmarked ? Color(red: 0.15, green: 0.55, blue: 0.98) : Color(red: 0.1, green: 0.1, blue: 0.1))
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 12)
                
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 20) {
                        
                        // Title & Subtitle Header
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Fundamental Rights")
                                .font(.system(size: 28, weight: .bold, design: .serif))
                                .foregroundColor(Color(red: 0.1, green: 0.1, blue: 0.1))
                            
                            Text("Liberty, equality and due process under Part III of the Constitution.")
                                .font(.system(size: 14, weight: .regular))
                                .foregroundColor(Color.gray.opacity(0.85))
                                .lineSpacing(3)
                        }
                        .padding(.top, 8)
                        
                        // Summary Banner with Dynamic Progress Bar
                        VStack(alignment: .leading, spacing: 10) {
                            HStack(spacing: 10) {
                                Image(systemName: "doc.text.fill")
                                    .font(.system(size: 16))
                                    .foregroundColor(Color(red: 0.25, green: 0.25, blue: 0.25))
                                
                                Text("6 key articles · 5 landmark cases")
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundColor(Color(red: 0.2, green: 0.2, blue: 0.2))
                                
                                Spacer()
                                
                                Text("\(completedCount)/\(cases.count) completed")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundColor(Color.gray.opacity(0.75))
                            }
                            
                            GeometryReader { geo in
                                ZStack(alignment: .leading) {
                                    Capsule()
                                        .fill(Color.gray.opacity(0.2))
                                        .frame(height: 5)
                                    
                                    Capsule()
                                        .fill(Color(red: 0.15, green: 0.65, blue: 0.35))
                                        .frame(width: geo.size.width * progressFraction, height: 5)
                                }
                            }
                            .frame(height: 5)
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 14)
                        .background(Color(red: 0.91, green: 0.88, blue: 0.82))
                        .cornerRadius(14)
                        
                        // Landmark Cases Section Header
                        HStack {
                            Text("LANDMARK CASES")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundColor(Color.gray.opacity(0.8))
                                .tracking(1.2)
                            
                            Spacer()
                        }
                        .padding(.top, 4)
                        
                        // Cases List Container Card
                        VStack(spacing: 0) {
                            ForEach(Array(cases.enumerated()), id: \.element.id) { index, landmarkCase in
                                Button(action: {
                                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                        cases[index].isCompleted.toggle()
                                    }
                                }) {
                                    HStack(spacing: 14) {
                                        ZStack {
                                            Circle()
                                                .fill(landmarkCase.isCompleted ? Color(red: 0.85, green: 0.95, blue: 0.88) : Color.gray.opacity(0.1))
                                                .frame(width: 38, height: 38)
                                            
                                            Image(systemName: landmarkCase.isCompleted ? "checkmark" : "doc.text")
                                                .font(.system(size: 14, weight: .semibold))
                                                .foregroundColor(landmarkCase.isCompleted ? Color(red: 0.15, green: 0.65, blue: 0.35) : Color.black.opacity(0.6))
                                        }
                                        
                                        VStack(alignment: .leading, spacing: 3) {
                                            Text(landmarkCase.title)
                                                .font(.system(size: 15, weight: .bold))
                                                .foregroundColor(Color(red: 0.1, green: 0.1, blue: 0.1))
                                                .multilineTextAlignment(.leading)
                                            
                                            Text("\(landmarkCase.year) · \(landmarkCase.category)")
                                                .font(.system(size: 12, weight: .medium))
                                                .foregroundColor(Color.gray.opacity(0.65))
                                        }
                                        
                                        Spacer()
                                        
                                        Image(systemName: landmarkCase.isCompleted ? "checkmark.circle.fill" : "circle")
                                            .font(.system(size: 20))
                                            .foregroundColor(landmarkCase.isCompleted ? Color(red: 0.15, green: 0.65, blue: 0.35) : Color.gray.opacity(0.35))
                                    }
                                    .padding(.horizontal, 16)
                                    .padding(.vertical, 14)
                                }
                                
                                if index < cases.count - 1 {
                                    Divider()
                                        .padding(.leading, 68)
                                }
                            }
                        }
                        .background(Color.white)
                        .cornerRadius(18)
                        .shadow(color: Color.black.opacity(0.02), radius: 6, x: 0, y: 3)
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 24)
                }
                
                // Bottom Start Topic Quiz Button
                Button(action: {
                    navigateToCaseStudy = true
                }) {
                    Text("Start topic quiz")
                        .font(.system(size: 16, weight: .semibold))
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
        .navigationDestination(isPresented: $navigateToCaseStudy) {
            CaseStudyView()
        }
    }
}

#Preview {
    TopicDetailView()
}
