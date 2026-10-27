//
//  CaseStudyView.swift
//  com.srmist.casewise
//
//  Created by user@21 on 25/10/26.
//

import Foundation
import SwiftUI

struct TakeawayItem: Identifiable {
    let id = UUID()
    let text: String
}

struct CaseStudyView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var isBookmarked = false
    @State private var navigateToQuiz = false
    
    let takeaways: [TakeawayItem] = [
        TakeawayItem(text: "Personal liberty has a broad meaning."),
        TakeawayItem(text: "Articles 14, 19 and 21 work together."),
        TakeawayItem(text: "State procedure cannot be arbitrary.")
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
                    
                    Text("Case study")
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
                    VStack(alignment: .leading, spacing: 22) {
                        
                        // Header Section
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Maneka Gandhi\nv. Union of India")
                                .font(.system(size: 28, weight: .bold, design: .serif))
                                .foregroundColor(Color(red: 0.1, green: 0.1, blue: 0.1))
                                .lineSpacing(2)
                            
                            Text("SUPREME COURT OF INDIA · 1978")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundColor(Color.gray.opacity(0.75))
                                .tracking(1.0)
                        }
                        .padding(.top, 8)
                        
                        // The Case Section
                        VStack(alignment: .leading, spacing: 8) {
                            Text("THE CASE")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundColor(Color.gray.opacity(0.8))
                                .tracking(1.2)
                            
                            Text("The government impounded Maneka Gandhi's passport without giving her a hearing. She challenged the action as a violation of personal liberty.")
                                .font(.system(size: 15, weight: .regular))
                                .foregroundColor(Color(red: 0.15, green: 0.15, blue: 0.15))
                                .lineSpacing(4)
                        }
                        
                        // Article Highlight Card
                        VStack(alignment: .leading, spacing: 10) {
                            HStack(spacing: 8) {
                                Image(systemName: "scales")
                                    .font(.system(size: 16))
                                    .foregroundColor(Color.black.opacity(0.75))
                                
                                Text("ARTICLE 21")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundColor(Color.black.opacity(0.8))
                                    .tracking(1.0)
                            }
                            
                            Text("\"Procedure established by law\" must be fair, just and reasonable.")
                                .font(.system(size: 17, weight: .bold, design: .serif))
                                .foregroundColor(Color(red: 0.1, green: 0.1, blue: 0.1))
                                .lineSpacing(3)
                        }
                        .padding(18)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color(red: 0.91, green: 0.88, blue: 0.82))
                        .cornerRadius(16)
                        
                        // Key Takeaways Section
                        VStack(alignment: .leading, spacing: 14) {
                            Text("KEY TAKEAWAYS")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundColor(Color.gray.opacity(0.8))
                                .tracking(1.2)
                            
                            VStack(spacing: 12) {
                                ForEach(takeaways) { item in
                                    HStack(spacing: 12) {
                                        ZStack {
                                            Circle()
                                                .fill(Color(red: 0.85, green: 0.95, blue: 0.88))
                                                .frame(width: 26, height: 26)
                                            
                                            Image(systemName: "checkmark")
                                                .font(.system(size: 12, weight: .bold))
                                                .foregroundColor(Color(red: 0.15, green: 0.65, blue: 0.35))
                                        }
                                        
                                        Text(item.text)
                                            .font(.system(size: 15, weight: .medium))
                                            .foregroundColor(Color(red: 0.1, green: 0.1, blue: 0.1))
                                        
                                        Spacer()
                                    }
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 24)
                }
                
                // Bottom Start 5 Questions Button
                Button(action: {
                    navigateToQuiz = true
                }) {
                    Text("Start 5 questions")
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
        .navigationDestination(isPresented: $navigateToQuiz) {
            QuizQuestionsView()
        }
    }
}

#Preview {
    CaseStudyView()
}
