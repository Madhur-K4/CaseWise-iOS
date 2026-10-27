//
//  StreakDetailView.swift
//  com.srmist.casewise
//
//  Created by user@21 on 24/10/26.
//

import Foundation
import SwiftUI

struct StreakDetailView: View {
    @Environment(\.dismiss) private var dismiss
    
    let activeDays: Set<Int> = [1, 2, 3, 4, 5, 6, 7, 10, 11, 14, 15, 18, 19, 20, 21, 22, 23, 24]
    let daysOfWeek = ["S", "M", "T", "W", "T", "F", "S"]
    let columns = Array(repeating: GridItem(.flexible()), count: 7)
    
    var body: some View {
        ZStack {
            Color(red: 0.95, green: 0.93, blue: 0.88)
                .ignoresSafeArea()
            
            VStack(spacing: 20) {
                // Top Drag Indicator
                Capsule()
                    .fill(Color.gray.opacity(0.35))
                    .frame(width: 38, height: 5)
                    .padding(.top, 12)
                
                // Header Banner (Fixed visibility with ample top padding)
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 8) {
                            Text("7 Day Streak")
                                .font(.system(size: 26, weight: .bold, design: .serif))
                                .foregroundColor(Color(red: 0.1, green: 0.1, blue: 0.1))
                            
                            Text("🔥")
                                .font(.system(size: 22))
                        }
                        
                        Text("You're on a roll! Keep learning daily.")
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
                
                // Streak Stats Summary Card
                HStack(spacing: 16) {
                    VStack(spacing: 4) {
                        Text("7")
                            .font(.system(size: 22, weight: .bold))
                            .foregroundColor(.orange)
                        Text("Current")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundColor(Color.gray.opacity(0.7))
                    }
                    .frame(maxWidth: .infinity)
                    
                    Divider()
                        .frame(height: 32)
                    
                    VStack(spacing: 4) {
                        Text("14")
                            .font(.system(size: 22, weight: .bold))
                            .foregroundColor(Color(red: 0.1, green: 0.1, blue: 0.1))
                        Text("Longest")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundColor(Color.gray.opacity(0.7))
                    }
                    .frame(maxWidth: .infinity)
                    
                    Divider()
                        .frame(height: 32)
                    
                    VStack(spacing: 4) {
                        Text("18")
                            .font(.system(size: 22, weight: .bold))
                            .foregroundColor(Color(red: 0.15, green: 0.55, blue: 0.98))
                        Text("Total Days")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundColor(Color.gray.opacity(0.7))
                    }
                    .frame(maxWidth: .infinity)
                }
                .padding(.vertical, 16)
                .background(Color.white)
                .cornerRadius(18)
                .padding(.horizontal, 24)
                .shadow(color: Color.black.opacity(0.02), radius: 6, x: 0, y: 3)
                
                // Calendar Card
                VStack(spacing: 18) {
                    HStack {
                        Text("October 2026")
                            .font(.system(size: 17, weight: .bold))
                            .foregroundColor(Color(red: 0.1, green: 0.1, blue: 0.1))
                        
                        Spacer()
                        
                        HStack(spacing: 12) {
                            Button(action: {}) {
                                Image(systemName: "chevron.left")
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundColor(Color.gray.opacity(0.6))
                            }
                            
                            Button(action: {}) {
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundColor(Color.gray.opacity(0.6))
                            }
                        }
                    }
                    
                    HStack {
                        ForEach(daysOfWeek, id: \.self) { day in
                            Text(day)
                                .font(.system(size: 13, weight: .bold))
                                .foregroundColor(Color.gray.opacity(0.45))
                                .frame(maxWidth: .infinity)
                        }
                    }
                    
                    // Calendar Days Grid with Visible Numbers Over Flame Accent
                    LazyVGrid(columns: columns, spacing: 10) {
                        ForEach(0..<4, id: \.self) { _ in
                            Text("")
                                .frame(maxWidth: .infinity)
                        }
                        
                        ForEach(1...31, id: \.self) { day in
                            let isActive = activeDays.contains(day)
                            
                            ZStack {
                                if isActive {
                                    // Subtle Flame Icon Background Badge
                                    Text("🔥")
                                        .font(.system(size: 26))
                                        .opacity(0.35)
                                    
                                    // High-visibility Date Text on Top
                                    Text("\(day)")
                                        .font(.system(size: 14, weight: .bold))
                                        .foregroundColor(Color(red: 0.75, green: 0.25, blue: 0.0))
                                } else {
                                    Text("\(day)")
                                        .font(.system(size: 14, weight: .medium))
                                        .foregroundColor(Color.black.opacity(0.65))
                                }
                            }
                            .frame(width: 38, height: 38)
                        }
                    }
                }
                .padding(20)
                .background(Color.white)
                .cornerRadius(20)
                .padding(.horizontal, 24)
                .shadow(color: Color.black.opacity(0.03), radius: 8, x: 0, y: 4)
                
                Spacer()
            }
        }
    }
}

#Preview {
    StreakDetailView()
}
