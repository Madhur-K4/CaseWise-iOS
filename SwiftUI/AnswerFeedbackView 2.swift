//
//  AnswerFeedbackView.swift
//  com.srmist.casewise
//
//  Created by user@21 on 25/10/26.
//

import Foundation
import SwiftUI

struct AnswerFeedbackView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var navigateToPerformance = false
    
    var isCorrect: Bool = true
    var isLastQuestion: Bool = false
    var whyRightText: String = "In Maneka Gandhi, the Court expanded Article 21. A law affecting personal liberty must follow a procedure that is not arbitrary, fanciful or oppressive."
    var keyTakeawayText: String = "Article 21 protects substantive fairness, not merely formal procedure."
    var onNext: (() -> Void)? = nil
    
    var body: some View {
        ZStack {
            Color(red: 0.95, green: 0.93, blue: 0.88)
                .ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Top Navigation Bar
                HStack {
                    Button(action: {
                        dismiss()
                        if !isLastQuestion {
                            onNext?()
                        }
                    }) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 18, weight: .medium))
                            .foregroundColor(Color(red: 0.15, green: 0.55, blue: 0.98))
                            .frame(width: 38, height: 38)
                            .background(Color.black.opacity(0.04))
                            .clipShape(Circle())
                    }
                    
                    Spacer()
                    
                    Text("Answer feedback")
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
                .padding(.bottom, 24)
                
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 28) {
                        
                        // Status Badge
                        VStack(spacing: 12) {
                            ZStack {
                                Circle()
                                    .fill(isCorrect ? Color(red: 0.85, green: 0.96, blue: 0.88) : Color.red.opacity(0.12))
                                    .frame(width: 80, height: 80)
                                
                                Image(systemName: isCorrect ? "checkmark" : "xmark")
                                    .font(.system(size: 32, weight: .bold))
                                    .foregroundColor(isCorrect ? Color(red: 0.15, green: 0.65, blue: 0.35) : .red)
                            }
                            
                            Text(isCorrect ? "Correct" : "Incorrect")
                                .font(.system(size: 28, weight: .bold))
                                .foregroundColor(isCorrect ? Color(red: 0.15, green: 0.65, blue: 0.35) : .red)
                        }
                        .padding(.top, 12)
                        
                        // Explanation
                        VStack(alignment: .leading, spacing: 10) {
                            Text(isCorrect ? "WHY THIS IS RIGHT" : "EXPLANATION")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundColor(Color.gray.opacity(0.8))
                                .tracking(1.2)
                            
                            Text(whyRightText)
                                .font(.system(size: 15, weight: .regular))
                                .foregroundColor(Color(red: 0.15, green: 0.15, blue: 0.15))
                                .lineSpacing(4)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        
                        // Key Takeaway Box
                        VStack(alignment: .leading, spacing: 10) {
                            HStack(spacing: 8) {
                                Image(systemName: "lightbulb")
                                    .font(.system(size: 16))
                                    .foregroundColor(Color.black.opacity(0.75))
                                
                                Text("KEY TAKEAWAY")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundColor(Color.black.opacity(0.8))
                                    .tracking(1.0)
                            }
                            
                            Text(keyTakeawayText)
                                .font(.system(size: 15, weight: .bold))
                                .foregroundColor(Color(red: 0.1, green: 0.1, blue: 0.1))
                                .lineSpacing(3)
                        }
                        .padding(18)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color(red: 0.91, green: 0.88, blue: 0.82))
                        .cornerRadius(16)
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 24)
                }
                
                // Bottom Button
                Button(action: {
                    if isLastQuestion {
                        navigateToPerformance = true
                    } else {
                        dismiss()
                        onNext?()
                    }
                }) {
                    Text(isLastQuestion ? "Check Progress" : "Next Question")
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
        .navigationDestination(isPresented: $navigateToPerformance) {
            PerformanceView(onReturnHome: {
                dismiss()
                onNext?()
            })
        }
    }
}

#Preview {
    AnswerFeedbackView(isCorrect: true, isLastQuestion: true)
}
