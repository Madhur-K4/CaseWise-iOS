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
    
    var scorePercentage: Int = 80
    var correctCount: Int = 4
    var totalQuestions: Int = 5
    var onReturnHome: (() -> Void)? = nil
    
    let reviewItems: [ReviewItem] = [
        ReviewItem(title: "Reasonableness test", subtitle: "Review Article 14 with Article 21"),
        ReviewItem(title: "Judicial review", subtitle: "Revisit the court's scope of review"),
        ReviewItem(title: "Article 21", subtitle: "Practise one more landmark case")
    ]
    
    private var performanceReportText: String {
        """
        CASEWISE PERFORMANCE REPORT
        Topic: Maneka Gandhi v. Union of India
        Score: \(scorePercentage)% (\(correctCount)/\(totalQuestions) Correct)
        Status: Good progress
        
        Recommended Reviews:
        - Reasonableness test (Article 14 with Article 21)
        - Judicial review (Scope of court review)
        - Article 21 (Landmark cases practice)
        """
    }
    
    var body: some View {
        ZStack {
            Color(red: 0.95, green: 0.93, blue: 0.88)
                .ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Top Navigation Bar
                HStack {
                    // Back Button -> Returns to Home Page
                    Button(action: {
                        dismiss()
                        onReturnHome?()
                    }) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 18, weight: .medium))
                            .foregroundColor(Color(red: 0.15, green: 0.55, blue: 0.98))
                            .frame(width: 38, height: 38)
                            .background(Color.black.opacity(0.04))
                            .clipShape(Circle())
                    }
                    
                    Spacer()
                    
                    Text("Performance")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundColor(Color(red: 0.1, green: 0.1, blue: 0.1))
                    
                    Spacer()
                    
                    // Native iOS Share Sheet Trigger
                    ShareLink(
                        item: performanceReportText,
                        subject: Text("Casewise Performance Report"),
                        message: Text(performanceReportText)
                    ) {
                        Image(systemName: "square.and.arrow.up")
                            .font(.system(size: 18, weight: .medium))
                            .foregroundColor(Color(red: 0.1, green: 0.1, blue: 0.1))
                            .frame(width: 38, height: 38)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 20)
                
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 28) {
                        
                        // Score Ring & Result Metric Box
                        HStack(spacing: 20) {
                            ZStack {
                                Circle()
                                    .stroke(Color.gray.opacity(0.18), lineWidth: 10)
                                    .frame(width: 104, height: 104)
                                
                                Circle()
                                    .trim(from: 0, to: CGFloat(scorePercentage) / 100.0)
                                    .stroke(
                                        Color(red: 0.15, green: 0.65, blue: 0.55),
                                        style: StrokeStyle(lineWidth: 10, lineCap: .round)
                                    )
                                    .rotationEffect(.degrees(-90))
                                    .frame(width: 104, height: 104)
                                
                                VStack(spacing: 2) {
                                    Text("\(scorePercentage)%")
                                        .font(.system(size: 22, weight: .bold))
                                        .foregroundColor(Color(red: 0.1, green: 0.1, blue: 0.1))
                                    
                                    Text("Correct")
                                        .font(.system(size: 11, weight: .medium))
                                        .foregroundColor(Color.gray.opacity(0.7))
                                }
                            }
                            
                            VStack(alignment: .leading, spacing: 6) {
                                Text("YOUR RESULT")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundColor(Color.gray.opacity(0.8))
                                    .tracking(1.2)
                                
                                Text("Good progress")
                                    .font(.system(size: 22, weight: .bold))
                                    .foregroundColor(Color(red: 0.15, green: 0.65, blue: 0.45))
                                
                                Text("\(correctCount) of \(totalQuestions) answers correct. One focused review will make this stick.")
                                    .font(.system(size: 13, weight: .regular))
                                    .foregroundColor(Color.gray.opacity(0.75))
                                    .lineSpacing(2)
                            }
                        }
                        .padding(.top, 8)
                        
                        // Recommended Review Section
                        VStack(alignment: .leading, spacing: 14) {
                            Text("RECOMMENDED REVIEW")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundColor(Color.gray.opacity(0.8))
                                .tracking(1.2)
                            
                            VStack(spacing: 0) {
                                ForEach(Array(reviewItems.enumerated()), id: \.element.id) { index, item in
                                    Button(action: {}) {
                                        HStack(spacing: 14) {
                                            ZStack {
                                                Circle()
                                                    .fill(Color.red.opacity(0.1))
                                                    .frame(width: 32, height: 32)
                                                
                                                Image(systemName: "xmark")
                                                    .font(.system(size: 12, weight: .bold))
                                                    .foregroundColor(.red.opacity(0.8))
                                            }
                                            
                                            VStack(alignment: .leading, spacing: 3) {
                                                Text(item.title)
                                                    .font(.system(size: 15, weight: .bold))
                                                    .foregroundColor(Color(red: 0.1, green: 0.1, blue: 0.1))
                                                
                                                Text(item.subtitle)
                                                    .font(.system(size: 12, weight: .medium))
                                                    .foregroundColor(Color.gray.opacity(0.65))
                                            }
                                            
                                            Spacer()
                                            
                                            Image(systemName: "chevron.right")
                                                .font(.system(size: 13, weight: .semibold))
                                                .foregroundColor(Color.gray.opacity(0.35))
                                        }
                                        .padding(.horizontal, 16)
                                        .padding(.vertical, 14)
                                    }
                                    
                                    if index < reviewItems.count - 1 {
                                        Divider()
                                            .padding(.leading, 62)
                                    }
                                }
                            }
                            .background(Color.white)
                            .cornerRadius(18)
                            .shadow(color: Color.black.opacity(0.02), radius: 6, x: 0, y: 3)
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 24)
                }
                
                // Bottom Button
                Button(action: {
                    dismiss()
                    onReturnHome?()
                }) {
                    Text("Start focus session")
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
    }
}

#Preview {
    PerformanceView()
}
