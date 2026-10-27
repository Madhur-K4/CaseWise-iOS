//
//  ReviewSyllabusView.swift
//  com.srmist.casewise
//
//  Created by user@21 on 24/10/26.
//

import Foundation
import SwiftUI

// Model for Subject Items
struct SubjectItem: Identifiable {
    let id = UUID()
    let title: String
    let subtitle: String
    let iconName: String
    var isSelected: Bool
}

struct ReviewSyllabusView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var navigateToDashboard = false
    
    @State private var subjects: [SubjectItem] = [
        SubjectItem(
            title: "Criminal Justice & Human Rights",
            subtitle: "Rights during investigation, trial and sentencing",
            iconName: "scales",
            isSelected: true
        ),
        SubjectItem(
            title: "Cybercrimes & Cyber Forensics",
            subtitle: "Online crime, digital evidence and investigation",
            iconName: "cloud",
            isSelected: true
        ),
        SubjectItem(
            title: "Criminology, Penology & Victimology",
            subtitle: "Crime, causes, punishment and victims",
            iconName: "person.crop.circle",
            isSelected: true
        ),
        SubjectItem(
            title: "Medical Jurisprudence & Forensic Science",
            subtitle: "Forensics, medical evidence and law",
            iconName: "person.crop.circle",
            isSelected: false
        )
    ]
    
    private var selectedCount: Int {
        subjects.filter { $0.isSelected }.count
    }
    
    var body: some View {
        ZStack {
            // Background Color extending into safe areas
            Color(red: 0.95, green: 0.93, blue: 0.88)
                .ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Navigation Bar Header
                HStack {
                    Button(action: {
                        dismiss()
                    }) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 20, weight: .medium))
                            .foregroundColor(Color(red: 0.15, green: 0.55, blue: 0.98))
                    }
                    
                    Spacer()
                    
                    Text("Review syllabus")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundColor(Color(red: 0.1, green: 0.15, blue: 0.2))
                    
                    Spacer()
                    
                    Image(systemName: "chevron.left")
                        .font(.system(size: 20))
                        .opacity(0)
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 20)
                
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 16) {
                        
                        // 1. Uploaded File Card
                        HStack(spacing: 12) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 8)
                                    .fill(Color.red.opacity(0.1))
                                    .frame(width: 38, height: 44)
                                
                                Image(systemName: "doc.text.fill")
                                    .font(.system(size: 20))
                                    .foregroundColor(.red.opacity(0.8))
                            }
                            
                            VStack(alignment: .leading, spacing: 3) {
                                Text("LL.M. Criminal Law & Criminal Justice")
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundColor(Color(red: 0.1, green: 0.15, blue: 0.2))
                                
                                Text("SRM University · 2020–2021")
                                    .font(.system(size: 12, weight: .regular))
                                    .foregroundColor(Color.gray.opacity(0.7))
                            }
                            
                            Spacer()
                            
                            Button(action: {}) {
                                Image(systemName: "xmark")
                                    .font(.system(size: 14, weight: .medium))
                                    .foregroundColor(.black.opacity(0.6))
                            }
                        }
                        .padding(14)
                        .background(Color.white)
                        .cornerRadius(14)
                        
                        // 2. Info Banner
                        HStack(spacing: 12) {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 28))
                                .foregroundColor(Color(red: 0.15, green: 0.65, blue: 0.45))
                            
                            VStack(alignment: .leading, spacing: 2) {
                                Text("We found 12 subjects across 2 semesters.")
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundColor(Color(red: 0.15, green: 0.55, blue: 0.35))
                                
                                Text("Please review and confirm.")
                                    .font(.system(size: 13, weight: .regular))
                                    .foregroundColor(Color.gray.opacity(0.7))
                            }
                            Spacer()
                        }
                        .padding(14)
                        .background(Color(red: 0.91, green: 0.88, blue: 0.82))
                        .cornerRadius(14)
                        
                        // 3. Subjects Section Header
                        HStack {
                            Text("Subjects (\(selectedCount) of 12)")
                                .font(.system(size: 18, weight: .bold))
                                .foregroundColor(Color(red: 0.1, green: 0.2, blue: 0.35))
                            Spacer()
                        }
                        .padding(.top, 8)
                        
                        // 4. Subject Cards List
                        ForEach($subjects) { $subject in
                            Button(action: {
                                subject.isSelected.toggle()
                            }) {
                                HStack(spacing: 14) {
                                    ZStack {
                                        RoundedRectangle(cornerRadius: 10)
                                            .fill(Color(red: 0.9, green: 0.86, blue: 0.80))
                                            .frame(width: 44, height: 44)
                                        
                                        Image(systemName: subject.iconName)
                                            .font(.system(size: 18, weight: .regular))
                                            .foregroundColor(.black.opacity(0.75))
                                    }
                                    
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(subject.title)
                                            .font(.system(size: 14, weight: .bold))
                                            .foregroundColor(Color(red: 0.1, green: 0.15, blue: 0.2))
                                            .multilineTextAlignment(.leading)
                                        
                                        Text(subject.subtitle)
                                            .font(.system(size: 12, weight: .regular))
                                            .foregroundColor(Color.gray.opacity(0.7))
                                            .multilineTextAlignment(.leading)
                                    }
                                    
                                    Spacer()
                                    
                                    Image(systemName: subject.isSelected ? "checkmark.square.fill" : "square")
                                        .font(.system(size: 22))
                                        .foregroundColor(subject.isSelected ? .black : Color.gray.opacity(0.4))
                                }
                                .padding(12)
                                .background(Color.white)
                                .cornerRadius(14)
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                }
                
                // Continue Button
                Button(action: {
                    navigateToDashboard = true
                }) {
                    Text("Continue")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                        .background(Color.black)
                        .cornerRadius(26)
                }
                .padding(.horizontal, 24)
                .padding(.top, 12)
                .padding(.bottom, 12)
            }
        }
        .navigationBarHidden(true)
        .navigationDestination(isPresented: $navigateToDashboard) {
            DashboardView()
        }
    }
}

#Preview {
    ReviewSyllabusView()
}
