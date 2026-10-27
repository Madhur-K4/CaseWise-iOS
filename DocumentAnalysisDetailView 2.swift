//
//  DocumentAnalysisDetailView.swift
//  com.srmist.casewise
//
//  Created by user@21 on 25/10/26.
//

import Foundation
import SwiftUI

struct DocumentAnalysisDetailView: View {
    @Environment(\.dismiss) private var dismiss
    var onDone: (() -> Void)? = nil
    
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
                    
                    Text("Document Analysis")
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
                .padding(.bottom, 16)
                
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 20) {
                        
                        // Header Box
                        VStack(alignment: .leading, spacing: 6) {
                            Text("legal-document.pdf")
                                .font(.system(size: 22, weight: .bold, design: .serif))
                                .foregroundColor(Color(red: 0.1, green: 0.1, blue: 0.1))
                            
                            Text("Extracted Legal Summary & Key Provisions")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundColor(Color.gray.opacity(0.75))
                        }
                        
                        // Statement of Facts
                        VStack(alignment: .leading, spacing: 8) {
                            HStack(spacing: 6) {
                                Image(systemName: "doc.text.fill")
                                    .font(.system(size: 14))
                                    .foregroundColor(Color(red: 0.15, green: 0.55, blue: 0.98))
                                
                                Text("STATEMENT OF FACTS")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundColor(Color.gray.opacity(0.8))
                                    .tracking(1.0)
                            }
                            
                            Text("The document details a property dispute involving land title claims under statutory provisions. Key evidence submitted includes registered deeds and municipal tax receipts.")
                                .font(.system(size: 14, weight: .regular))
                                .foregroundColor(Color(red: 0.15, green: 0.15, blue: 0.15))
                                .lineSpacing(3)
                        }
                        .padding(16)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.white)
                        .cornerRadius(16)
                        .shadow(color: Color.black.opacity(0.02), radius: 4, x: 0, y: 2)
                        
                        // Property Details
                        VStack(alignment: .leading, spacing: 8) {
                            HStack(spacing: 6) {
                                Image(systemName: "building.2.fill")
                                    .font(.system(size: 14))
                                    .foregroundColor(.orange)
                                
                                Text("PROPERTY DETAILS")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundColor(Color.gray.opacity(0.8))
                                    .tracking(1.0)
                            }
                            
                            Text("Survey No. 402/A, District Revenue Jurisdiction. Identified boundary restrictions match Schedule B covenants.")
                                .font(.system(size: 14, weight: .regular))
                                .foregroundColor(Color(red: 0.15, green: 0.15, blue: 0.15))
                                .lineSpacing(3)
                        }
                        .padding(16)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.white)
                        .cornerRadius(16)
                        .shadow(color: Color.black.opacity(0.02), radius: 4, x: 0, y: 2)
                        
                        // Key Legal Takeaway
                        VStack(alignment: .leading, spacing: 8) {
                            HStack(spacing: 6) {
                                Image(systemName: "lightbulb.fill")
                                    .font(.system(size: 14))
                                    .foregroundColor(Color(red: 0.15, green: 0.65, blue: 0.35))
                                
                                Text("ANALYSIS RESULT")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundColor(Color.gray.opacity(0.8))
                                    .tracking(1.0)
                            }
                            
                            Text("High relevance to Property & Transfer of Property Act (Section 54). Recommended for inclusion under Syllabus Module 3.")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundColor(Color(red: 0.1, green: 0.1, blue: 0.1))
                                .lineSpacing(3)
                        }
                        .padding(16)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color(red: 0.91, green: 0.88, blue: 0.82))
                        .cornerRadius(16)
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 24)
                }
                
                // Done Button Calls the Callback
                Button(action: {
                    dismiss()
                    onDone?()
                }) {
                    Text("Done")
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
    DocumentAnalysisDetailView(onDone: nil)
}
