//
//  StudyTimeDetailView.swift
//  com.srmist.casewise
//
//  Created by user@21 on 24/10/26.
//

import Foundation
import SwiftUI

struct StudySessionCategory: Identifiable {
    let id = UUID()
    let title: String
    let durationMinutes: Int
    let percentage: Double
    let icon: String
    let color: Color
}

struct StudyTimeDetailView: View {
    @Environment(\.dismiss) private var dismiss
    
    let totalMinutes = 42
    
    let categories: [StudySessionCategory] = [
        StudySessionCategory(
            title: "Constitutional Law",
            durationMinutes: 22,
            percentage: 0.52,
            icon: "building.columns.fill",
            color: Color(red: 0.15, green: 0.55, blue: 0.98)
        ),
        StudySessionCategory(
            title: "Case Analysis & Summaries",
            durationMinutes: 12,
            percentage: 0.28,
            icon: "doc.text.magnifyingglass",
            color: .purple
        ),
        StudySessionCategory(
            title: "Quiz & Flashcards",
            durationMinutes: 8,
            percentage: 0.20,
            icon: "brain.head.profile",
            color: .orange
        )
    ]
    
    var body: some View {
        ZStack {
            Color(red: 0.95, green: 0.93, blue: 0.88)
                .ignoresSafeArea()
            
            VStack(spacing: 20) {
                // Top Drag Handle
                Capsule()
                    .fill(Color.gray.opacity(0.35))
                    .frame(width: 38, height: 5)
                    .padding(.top, 12)
                
                // Header Banner
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 8) {
                            Text("Today's Activity")
                                .font(.system(size: 26, weight: .bold, design: .serif))
                                .foregroundColor(Color(red: 0.1, green: 0.1, blue: 0.1))
                            
                            Image(systemName: "clock.fill")
                                .font(.system(size: 20))
                                .foregroundColor(Color(red: 0.15, green: 0.55, blue: 0.98))
                        }
                        
                        Text("Breakdown of time spent studying today.")
                            .font(.system(size: 14, weight: .regular))
                            .foregroundColor(Color.gray.opacity(0.8))
                    }
                    
                    Spacer()
                    
                    Button(action: {
                        dismiss()
                    }) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 24))
                            .foregroundColor(Color.gray.opacity(0.35))
                    }
                }
                .padding(.horizontal, 24)
                .padding(.top, 8)
                
                // Total Time Metric Card
                VStack(spacing: 12) {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("TOTAL STUDY TIME")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundColor(Color.gray.opacity(0.7))
                                .tracking(1.0)
                            
                            HStack(alignment: .firstTextBaseline, spacing: 4) {
                                Text("42")
                                    .font(.system(size: 36, weight: .bold))
                                    .foregroundColor(Color(red: 0.1, green: 0.1, blue: 0.1))
                                
                                Text("mins")
                                    .font(.system(size: 18, weight: .semibold))
                                    .foregroundColor(Color.gray.opacity(0.8))
                            }
                        }
                        
                        Spacer()
                        
                        ZStack {
                            Circle()
                                .fill(Color(red: 0.15, green: 0.55, blue: 0.98).opacity(0.12))
                                .frame(width: 52, height: 52)
                            
                            Image(systemName: "chart.pie.fill")
                                .font(.system(size: 24))
                                .foregroundColor(Color(red: 0.15, green: 0.55, blue: 0.98))
                        }
                    }
                    
                    // Segmented Progress Bar
                    HStack(spacing: 4) {
                        ForEach(categories) { category in
                            Capsule()
                                .fill(category.color)
                                .frame(height: 8)
                                .frame(maxWidth: .infinity)
                        }
                    }
                }
                .padding(20)
                .background(Color.white)
                .cornerRadius(20)
                .padding(.horizontal, 24)
                .shadow(color: Color.black.opacity(0.02), radius: 6, x: 0, y: 3)
                
                // Categories Breakdown List
                VStack(alignment: .leading, spacing: 14) {
                    Text("UTILIZATION DETAILS")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(Color.gray.opacity(0.7))
                        .tracking(1.0)
                    
                    VStack(spacing: 12) {
                        ForEach(categories) { category in
                            HStack(spacing: 14) {
                                ZStack {
                                    Circle()
                                        .fill(category.color.opacity(0.12))
                                        .frame(width: 42, height: 42)
                                    
                                    Image(systemName: category.icon)
                                        .font(.system(size: 18, weight: .medium))
                                        .foregroundColor(category.color)
                                }
                                
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(category.title)
                                        .font(.system(size: 15, weight: .bold))
                                        .foregroundColor(Color(red: 0.1, green: 0.1, blue: 0.1))
                                    
                                    Text("\(Int(category.percentage * 100))% of daily target")
                                        .font(.system(size: 12, weight: .regular))
                                        .foregroundColor(Color.gray.opacity(0.7))
                                }
                                
                                Spacer()
                                
                                Text("\(category.durationMinutes) mins")
                                    .font(.system(size: 15, weight: .bold))
                                    .foregroundColor(Color(red: 0.1, green: 0.1, blue: 0.1))
                            }
                            
                            if category.id != categories.last?.id {
                                Divider()
                                    .padding(.leading, 56)
                            }
                        }
                    }
                    .padding(18)
                    .background(Color.white)
                    .cornerRadius(20)
                    .shadow(color: Color.black.opacity(0.03), radius: 8, x: 0, y: 4)
                }
                .padding(.horizontal, 24)
                
                Spacer()
            }
        }
    }
}

#Preview {
    StudyTimeDetailView()
}
