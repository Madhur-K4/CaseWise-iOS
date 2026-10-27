//
//  ProfileInformationView.swift
//  com.srmist.casewise
//
//  Created by user@21 on 25/10/26.
//

import Foundation
import SwiftUI

struct ProfileInformationView: View {
    @Environment(\.dismiss) private var dismiss
    
    @State private var name: String = "Aanya"
    @State private var email: String = "aanya@example.com"
    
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
                    
                    Text("Profile Information")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundColor(Color(red: 0.1, green: 0.1, blue: 0.1))
                    
                    Spacer()
                    
                    // Hidden spacer for centering header
                    Image(systemName: "chevron.left")
                        .font(.system(size: 18))
                        .opacity(0)
                        .frame(width: 38, height: 38)
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 16)
                
                ScrollView(.vertical, showsIndicators: false) {
                    VStack(spacing: 32) {
                        
                        // Centered Avatar
                        ZStack {
                            Circle()
                                .fill(Color.black)
                                .frame(width: 84, height: 84)
                            
                            Text("A")
                                .font(.system(size: 34, weight: .bold, design: .serif))
                                .foregroundColor(.white)
                        }
                        .padding(.top, 12)
                        
                        // Form Fields Section
                        VStack(alignment: .leading, spacing: 24) {
                            
                            // Name Field
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Name")
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundColor(Color(red: 0.1, green: 0.1, blue: 0.1))
                                
                                TextField("Enter name", text: $name)
                                    .font(.system(size: 16, weight: .regular))
                                    .foregroundColor(Color(red: 0.1, green: 0.1, blue: 0.1))
                                    .padding(.bottom, 8)
                                
                                Divider()
                                    .background(Color.gray.opacity(0.25))
                            }
                            
                            // Email Field
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Email")
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundColor(Color(red: 0.1, green: 0.1, blue: 0.1))
                                
                                TextField("Enter email", text: $email)
                                    .font(.system(size: 16, weight: .regular))
                                    .foregroundColor(Color(red: 0.1, green: 0.1, blue: 0.1))
                                    .keyboardType(.emailAddress)
                                    .autocapitalization(.none)
                                    .padding(.bottom, 8)
                                
                                Divider()
                                    .background(Color.gray.opacity(0.25))
                            }
                        }
                    }
                    .padding(.horizontal, 24)
                    .padding(.bottom, 40)
                }
            }
        }
        .navigationBarHidden(true)
    }
}

#Preview {
    ProfileInformationView()
}
