//
//  CaseSummaryView.swift
//  com.srmist.casewise
//
//  Created by user@21 on 25/10/26.
//

import Foundation
import SwiftUI

enum SummaryFramework: String, CaseIterable {
    case irac = "IRAC"
    case isac = "ISAC"
}

struct CaseSummarySection: Identifiable {
    let id = UUID()
    let letter: String
    let title: String
    let badgeText: String
    let content: String
}

struct CaseSummaryView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var selectedFramework: SummaryFramework = .irac
    @State private var isBookmarked = false
    @State private var showCopyAlert = false
    
    var caseTitle: String = "State of Maharashtra v. Salman Khan"
    var courtAndDate: String = "Bombay High Court · 10 December 2015"
    
    // IRAC Content Sections
    let iracSections: [CaseSummarySection] = [
        CaseSummarySection(
            letter: "I",
            title: "Issue",
            badgeText: "Question of law",
            content: "Whether the prosecution proved beyond reasonable doubt that Khan drove and knew his act was likely to cause death, rather than amounting only to negligence."
        ),
        CaseSummarySection(
            letter: "R",
            title: "Rule / Statute",
            badgeText: "IPC §§ 304 II, 304A",
            content: "IPC §304 Part II requires knowledge that death was likely. §304A covers rash or negligent death without that higher mental state. Identity and every element must be proved beyond reasonable doubt."
        ),
        CaseSummarySection(
            letter: "A",
            title: "Application",
            badgeText: "Facts applied",
            content: "Eyewitnesses, the collision, and blood-alcohol evidence supported the prosecution. Contradictions about the driver and deficient sample handling weakened identity, reliability, and the inference of knowledge."
        ),
        CaseSummarySection(
            letter: "C",
            title: "Conclusion",
            badgeText: "Likely outcome",
            content: "Reasonable doubt remained on identity and evidentiary reliability, so the High Court set aside the conviction and acquitted the accused."
        )
    ]
    
    // ISAC Content Sections
    let isacSections: [CaseSummarySection] = [
        CaseSummarySection(
            letter: "I",
            title: "Issue",
            badgeText: "Question of law",
            content: "Whether the prosecution proved beyond reasonable doubt that Salman Khan was driving the car during the accident and that his conduct satisfied the requirements of culpable homicide under Section 304 Part II IPC, along with the other offences charged."
        ),
        CaseSummarySection(
            letter: "S",
            title: "Statement of facts",
            badgeText: "IPC §§ 304 II, 304A",
            content: "Section 304 Part II IPC requires proof that the accused caused death with knowledge that the act was likely to cause death. In a criminal case, the prosecution must establish every essential element beyond reasonable doubt, and reasonable doubt must benefit the accused."
        ),
        CaseSummarySection(
            letter: "A",
            title: "Analysis",
            badgeText: "Facts applied",
            content: "The Court found weaknesses in the prosecution evidence, including contradictions and omissions in witness testimony, problems concerning the evidence about alcohol consumption, and shortcomings in establishing the evidentiary chain. These issues created reasonable doubt about the prosecution's case and Khan's involvement as the driver."
        ),
        CaseSummarySection(
            letter: "C",
            title: "Conclusion",
            badgeText: "Likely outcome",
            content: "The Bombay High Court held that the prosecution had failed to prove the charges against Salman Khan beyond reasonable doubt. It therefore allowed the appeal, set aside the Sessions Court's conviction and acquitted him of all charges."
        )
    ]
    
    private var currentSections: [CaseSummarySection] {
        selectedFramework == .irac ? iracSections : isacSections
    }
    
    private var formattedSummaryText: String {
        let sectionsText = currentSections.map { "\($0.title) (\($0.badgeText)):\n\($0.content)" }.joined(separator: "\n\n")
        return """
        CASEWISE SUMMARY (\(selectedFramework.rawValue))
        Title: \(caseTitle)
        Court & Date: \(courtAndDate)
        
        \(sectionsText)
        """
    }
    
    var body: some View {
        ZStack {
            Color(red: 0.95, green: 0.93, blue: 0.88)
                .ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Navigation Bar with Three Dots Options Menu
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
                    
                    Text("Case Summary")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundColor(Color(red: 0.1, green: 0.1, blue: 0.1))
                    
                    Spacer()
                    
                    // Options Dropdown Menu (Three Dots)
                    Menu {
                        // Option 1: Bookmark
                        Button(action: {
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                isBookmarked.toggle()
                            }
                        }) {
                            Label(
                                isBookmarked ? "Remove Bookmark" : "Bookmark Case",
                                systemImage: isBookmarked ? "bookmark.fill" : "bookmark"
                            )
                        }
                        
                        // Option 2: Copy Summary
                        Button(action: {
                            UIPasteboard.general.string = formattedSummaryText
                            showCopyAlert = true
                        }) {
                            Label("Copy Summary", systemImage: "doc.on.doc")
                        }
                        
                        // Option 3: Share
                        ShareLink(
                            item: formattedSummaryText,
                            subject: Text("\(caseTitle) Summary"),
                            message: Text(formattedSummaryText)
                        ) {
                            Label("Share Summary", systemImage: "square.and.arrow.up")
                        }
                        
                        // Option 4: Export / Download
                        ShareLink(
                            item: formattedSummaryText,
                            preview: SharePreview("\(caseTitle) Summary.txt")
                        ) {
                            Label("Download / Save File", systemImage: "arrow.down.doc")
                        }
                    } label: {
                        Image(systemName: "ellipsis")
                            .font(.system(size: 18, weight: .medium))
                            .foregroundColor(Color(red: 0.15, green: 0.55, blue: 0.98))
                            .frame(width: 38, height: 38)
                            .background(Color.black.opacity(0.04))
                            .clipShape(Circle())
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 16)
                
                // IRAC / ISAC Toggle
                HStack(spacing: 0) {
                    ForEach(SummaryFramework.allCases, id: \.self) { framework in
                        let isSelected = selectedFramework == framework
                        
                        Button(action: {
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.75)) {
                                selectedFramework = framework
                            }
                        }) {
                            Text(framework.rawValue)
                                .font(.system(size: 14, weight: .bold))
                                .foregroundColor(isSelected ? Color(red: 0.1, green: 0.1, blue: 0.1) : Color.gray.opacity(0.7))
                                .frame(maxWidth: .infinity)
                                .frame(height: 38)
                                .background(
                                    ZStack {
                                        if isSelected {
                                            RoundedRectangle(cornerRadius: 12)
                                                .fill(Color.white)
                                                .shadow(color: Color.black.opacity(0.04), radius: 3, x: 0, y: 1)
                                        }
                                    }
                                )
                        }
                    }
                }
                .padding(4)
                .background(Color(red: 0.9, green: 0.87, blue: 0.81))
                .cornerRadius(14)
                .padding(.horizontal, 20)
                .padding(.bottom, 20)
                
                // Main ScrollView
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 20) {
                        
                        // Case Header
                        HStack(alignment: .top) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(caseTitle)
                                    .font(.system(size: 22, weight: .bold, design: .serif))
                                    .foregroundColor(Color(red: 0.1, green: 0.1, blue: 0.1))
                                    .lineSpacing(2)
                                
                                Text(courtAndDate)
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundColor(Color.gray.opacity(0.75))
                            }
                            
                            Spacer()
                            
                            if isBookmarked {
                                Image(systemName: "bookmark.fill")
                                    .foregroundColor(Color(red: 0.15, green: 0.55, blue: 0.98))
                                    .font(.system(size: 18))
                            }
                        }
                        
                        // Cards List
                        VStack(spacing: 12) {
                            ForEach(currentSections) { section in
                                VStack(alignment: .leading, spacing: 10) {
                                    HStack(spacing: 10) {
                                        ZStack {
                                            Circle()
                                                .fill(Color.black)
                                                .frame(width: 26, height: 26)
                                            
                                            Text(section.letter)
                                                .font(.system(size: 13, weight: .bold))
                                                .foregroundColor(.white)
                                        }
                                        
                                        Text(section.title)
                                            .font(.system(size: 16, weight: .bold))
                                            .foregroundColor(Color(red: 0.1, green: 0.1, blue: 0.1))
                                        
                                        Spacer()
                                        
                                        Text(section.badgeText)
                                            .font(.system(size: 11, weight: .medium))
                                            .foregroundColor(Color.gray.opacity(0.85))
                                    }
                                    
                                    Text(section.content)
                                        .font(.system(size: 13, weight: .regular))
                                        .foregroundColor(Color(red: 0.15, green: 0.15, blue: 0.15))
                                        .lineSpacing(4)
                                        .multilineTextAlignment(.leading)
                                }
                                .padding(16)
                                .background(Color.white)
                                .cornerRadius(16)
                                .shadow(color: Color.black.opacity(0.02), radius: 6, x: 0, y: 2)
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 40)
                }
            }
        }
        .navigationBarHidden(true)
        .alert("Copied to Clipboard", isPresented: $showCopyAlert) {
            Button("OK", role: .cancel) { }
        } message: {
            Text("The \(selectedFramework.rawValue) case summary has been copied.")
        }
    }
}

#Preview {
    CaseSummaryView()
}
