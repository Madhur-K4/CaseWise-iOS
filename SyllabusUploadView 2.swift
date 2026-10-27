//
//  SyllabusUploadView.swift
//  com.srmist.casewise
//
//  Created by user@21 on 24/10/26.
//

import Foundation
import SwiftUI

enum UploadOrigin {
    case onboarding
    case studyTab
}

struct SyllabusUploadView: View {
    @Environment(\.dismiss) private var dismiss
    
    var origin: UploadOrigin = .onboarding
    
    @State private var navigateToCamera = false
    @State private var navigateToPreview = false
    @State private var navigateToReview = false
    @State private var navigateToAnalysis = false
    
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
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 10)
                
                // Upload Options Content
                VStack(spacing: 24) {
                    Spacer()
                    
                    // Central Illustration Frame
                    ZStack {
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(Color.gray.opacity(0.3), style: StrokeStyle(lineWidth: 1.5, dash: [6]))
                            .frame(width: 220, height: 200)
                        
                        VStack(spacing: 8) {
                            Image(systemName: "doc.text")
                                .font(.system(size: 40))
                                .foregroundColor(Color.gray.opacity(0.4))
                            
                            Rectangle()
                                .fill(Color.gray.opacity(0.2))
                                .frame(width: 60, height: 4)
                                .cornerRadius(2)
                            
                            Rectangle()
                                .fill(Color.gray.opacity(0.2))
                                .frame(width: 80, height: 4)
                                .cornerRadius(2)
                        }
                    }
                    
                    Spacer()
                    
                    // Action Buttons
                    VStack(spacing: 12) {
                        Button(action: {
                            navigateToCamera = true
                        }) {
                            HStack(spacing: 8) {
                                Image(systemName: "camera")
                                    .font(.system(size: 16, weight: .semibold))
                                
                                Text("Take Photo")
                                    .font(.system(size: 16, weight: .semibold))
                            }
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 52)
                            .background(Color.black)
                            .cornerRadius(26)
                        }
                        
                        Button(action: {
                            navigateToPreview = true
                        }) {
                            HStack(spacing: 8) {
                                Image(systemName: "doc.badge.plus")
                                    .font(.system(size: 16, weight: .semibold))
                                
                                Text("Upload Document")
                                    .font(.system(size: 16, weight: .semibold))
                            }
                            .foregroundColor(Color(red: 0.15, green: 0.55, blue: 0.98))
                            .frame(maxWidth: .infinity)
                            .frame(height: 52)
                            .background(Color(red: 0.92, green: 0.89, blue: 0.83))
                            .cornerRadius(26)
                        }
                    }
                    
                    Text("Supported formats: photos, screenshots and PDF documents.")
                        .font(.system(size: 12, weight: .regular))
                        .foregroundColor(Color.gray.opacity(0.75))
                        .multilineTextAlignment(.center)
                    
                    HStack(spacing: 8) {
                        Image(systemName: "doc.text")
                            .font(.system(size: 14))
                            .foregroundColor(Color.gray.opacity(0.6))
                        
                        Text("Your document is used only to identify potentially relevant legal references.")
                            .font(.system(size: 11, weight: .regular))
                            .foregroundColor(Color.gray.opacity(0.7))
                    }
                    .padding(.top, 8)
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 20)
            }
        }
        .navigationBarHidden(true)
        .navigationDestination(isPresented: $navigateToCamera) {
            CameraCaptureView()
        }
        .navigationDestination(isPresented: $navigateToPreview) {
            DocumentPreviewView(onAnalyze: {
                if origin == .onboarding {
                    navigateToReview = true
                } else {
                    navigateToAnalysis = true
                }
            })
        }
        .navigationDestination(isPresented: $navigateToReview) {
            // Login / Onboarding Route: Proceeds through Review Syllabus to Dashboard
            ReviewSyllabusView()
        }
        .navigationDestination(isPresented: $navigateToAnalysis) {
            // Study Tab Branch: Shows Document Analysis and dismisses back to Study Screen
            DocumentAnalysisDetailView(onDone: {
                dismiss()
            })
        }
    }
}

// MARK: - Document Preview View
struct DocumentPreviewView: View {
    @Environment(\.dismiss) private var dismiss
    var onAnalyze: (() -> Void)? = nil
    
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
                    
                    Text("Document Preview")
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
                
                VStack(spacing: 20) {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Statement of Facts")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundColor(Color(red: 0.1, green: 0.1, blue: 0.1))
                        
                        VStack(spacing: 6) {
                            Capsule().fill(Color.gray.opacity(0.2)).frame(height: 6)
                            Capsule().fill(Color.gray.opacity(0.2)).frame(height: 6)
                            Capsule().fill(Color.gray.opacity(0.2)).frame(height: 6)
                        }
                        .padding(.bottom, 8)
                        
                        Text("Property Details")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundColor(Color(red: 0.1, green: 0.1, blue: 0.1))
                        
                        VStack(spacing: 6) {
                            Capsule().fill(Color.gray.opacity(0.2)).frame(height: 6)
                            Capsule().fill(Color.gray.opacity(0.2)).frame(height: 6)
                        }
                    }
                    .padding(24)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .frame(height: 380)
                    .background(Color.white)
                    .cornerRadius(20)
                    .overlay(
                        RoundedRectangle(cornerRadius: 20)
                            .stroke(Color(red: 0.15, green: 0.55, blue: 0.98), lineWidth: 2)
                    )
                    
                    HStack(spacing: 12) {
                        Image(systemName: "doc.text")
                            .font(.system(size: 20))
                            .foregroundColor(Color.gray.opacity(0.7))
                        
                        VStack(alignment: .leading, spacing: 2) {
                            Text("legal-document.pdf")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundColor(Color(red: 0.1, green: 0.1, blue: 0.1))
                            
                            Text("1 page · 1.2 MB")
                                .font(.system(size: 12, weight: .regular))
                                .foregroundColor(Color.gray.opacity(0.7))
                        }
                        
                        Spacer()
                    }
                    .padding(.horizontal, 4)
                    
                    Spacer()
                    
                    Button(action: {
                        onAnalyze?()
                    }) {
                        Text("Analyze Document")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 52)
                            .background(Color(red: 0.15, green: 0.55, blue: 0.98))
                            .cornerRadius(26)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 16)
            }
        }
        .navigationBarHidden(true)
    }
}

#Preview {
    SyllabusUploadView(origin: .onboarding)
}

