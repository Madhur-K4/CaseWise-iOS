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
    @State private var showFileNotice = false
    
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
            CaseWisePalette.background
                .ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Navigation Bar Header
                HStack {
                    Button(action: {
                        dismiss()
                    }) {
                        Image(systemName: "chevron.left")
                            .font(.title3.weight(.medium))
                            .foregroundColor(CaseWisePalette.accent)
                    }
                    
                    Spacer()
                    
                    Text("Review syllabus")
                        .font(.headline.weight(.bold))
                        .foregroundColor(CaseWisePalette.ink)
                    
                    Spacer()
                    
                    Image(systemName: "chevron.left")
                        .font(.title3)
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
                                    .font(.title3)
                                    .foregroundColor(.red.opacity(0.8))
                            }
                            
                            VStack(alignment: .leading, spacing: 3) {
                                Text("LL.M. Criminal Law & Criminal Justice")
                                    .font(.subheadline.weight(.bold))
                                    .foregroundColor(CaseWisePalette.ink)
                                
                                Text("SRM University · 2020–2021")
                                    .font(.caption)
                                    .foregroundColor(Color.gray.opacity(0.7))
                            }
                            
                            Spacer()
                            
                            Button { showFileNotice = true } label: {
                                Image(systemName: "xmark")
                                    .font(.subheadline.weight(.medium))
                                    .foregroundColor(CaseWisePalette.ink.opacity(0.6))
                            }
                        }
                        .padding(14)
                        .background(CaseWisePalette.card)
                        .cornerRadius(14)
                        
                        // 2. Info Banner
                        HStack(spacing: 12) {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.title)
                                .foregroundColor(Color(red: 0.15, green: 0.65, blue: 0.45))
                            
                            VStack(alignment: .leading, spacing: 2) {
                                Text("We found 12 subjects across 2 semesters.")
                                    .font(.subheadline.weight(.bold))
                                    .foregroundColor(CaseWisePalette.successText)
                                
                                Text("Please review and confirm.")
                                    .font(.footnote)
                                    .foregroundColor(Color.gray.opacity(0.7))
                            }
                            Spacer()
                        }
                        .padding(14)
                        .background(CaseWisePalette.chip)
                        .cornerRadius(14)
                        
                        // 3. Subjects Section Header
                        HStack {
                            Text("Subjects (\(selectedCount) of 12)")
                                .font(.title3.weight(.bold))
                                .foregroundColor(SyllabusTheme.heading)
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
                                            .fill(CaseWisePalette.chip)
                                            .frame(width: 44, height: 44)
                                        
                                        Image(systemName: subject.iconName)
                                            .font(.title3)
                                            .foregroundColor(CaseWisePalette.ink.opacity(0.75))
                                    }
                                    
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(subject.title)
                                            .font(.subheadline.weight(.bold))
                                            .foregroundColor(CaseWisePalette.ink)
                                            .multilineTextAlignment(.leading)
                                        
                                        Text(subject.subtitle)
                                            .font(.caption)
                                            .foregroundColor(Color.gray.opacity(0.7))
                                            .multilineTextAlignment(.leading)
                                    }
                                    
                                    Spacer()
                                    
                                    Image(systemName: subject.isSelected ? "checkmark.square.fill" : "square")
                                        .font(.title2)
                                        .foregroundColor(subject.isSelected ? CaseWisePalette.ink : Color.gray.opacity(0.4))
                                }
                                .padding(12)
                                .background(CaseWisePalette.card)
                                .cornerRadius(14)
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                
                // Continue Button
                Button(action: {
                    navigateToDashboard = true
                }) {
                    Text("Continue")
                        .font(.headline)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                        .background(CaseWisePalette.primaryFill)
                        .cornerRadius(26)
                }
                .padding(.horizontal, 24)
                .padding(.top, 12)
                .padding(.bottom, 12)
            }
        }
        .navigationBarHidden(true)
        .navigationDestination(isPresented: $navigateToDashboard) {
            MainTabView()
        }
        .alert("Uploaded Syllabus", isPresented: $showFileNotice) {
            Button("OK", role: .cancel) { }
        } message: {
            Text("This sample review screen is not connected to an uploaded file. Use Analyze a Document from Study to inspect a local document.")
        }
    }
}

#Preview {
    ReviewSyllabusView()
}
