//
//  ProfileView.swift
//  com.srmist.casewise
//
//  Created by user@21 on 25/10/26.
//

import Foundation
import SwiftUI

struct ProfileView: View {
    @State private var showSignOutAlert = false
    @State private var navigateToProfileInfo = false
    @State private var navigateToSettings = false
    @State private var navigateToAbout = false
    
    var body: some View {
        ZStack {
            Color(red: 0.95, green: 0.93, blue: 0.88)
                .ignoresSafeArea()
            
            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 24) {
                    
                    // Profile Header & Avatar
                    VStack(spacing: 12) {
                        ZStack {
                            Circle()
                                .fill(Color.black)
                                .frame(width: 84, height: 84)
                            
                            Text("A")
                                .font(.system(size: 34, weight: .bold, design: .serif))
                                .foregroundColor(.white)
                        }
                        
                        VStack(spacing: 4) {
                            Text("Aanya")
                                .font(.system(size: 24, weight: .bold, design: .serif))
                                .foregroundColor(Color(red: 0.1, green: 0.1, blue: 0.1))
                            
                            Text("Law Student · SRMIST")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundColor(Color.gray.opacity(0.75))
                        }
                    }
                    .padding(.top, 24)
                    
                    // Group 1: Account & App Settings Card
                    VStack(spacing: 0) {
                        ProfileRowButton(
                            iconName: "person.fill",
                            title: "Profile Information",
                            titleColor: Color(red: 0.1, green: 0.1, blue: 0.1)
                        ) {
                            navigateToProfileInfo = true
                        }
                        
                        Divider()
                            .background(Color.gray.opacity(0.15))
                            .padding(.leading, 56)
                        
                        ProfileRowButton(
                            iconName: "gearshape.fill",
                            title: "Settings",
                            titleColor: Color(red: 0.1, green: 0.1, blue: 0.1)
                        ) {
                            navigateToSettings = true
                        }
                    }
                    .background(Color.white)
                    .cornerRadius(18)
                    .shadow(color: Color.black.opacity(0.02), radius: 6, x: 0, y: 2)
                    
                    // Group 2: About & Sign Out Card
                    VStack(spacing: 0) {
                        ProfileRowButton(
                            iconName: "info.circle.fill",
                            title: "About CaseWise",
                            titleColor: Color(red: 0.1, green: 0.1, blue: 0.1)
                        ) {
                            navigateToAbout = true
                        }
                        
                        Divider()
                            .background(Color.gray.opacity(0.15))
                            .padding(.leading, 56)
                        
                        ProfileRowButton(
                            iconName: "rectangle.portrait.and.arrow.right.fill",
                            title: "Sign Out",
                            titleColor: .red
                        ) {
                            showSignOutAlert = true
                        }
                    }
                    .background(Color.white)
                    .cornerRadius(18)
                    .shadow(color: Color.black.opacity(0.02), radius: 6, x: 0, y: 2)
                    
                    // Footer Version Tag
                    Text("CaseWise v1.0.2")
                        .font(.system(size: 12, weight: .regular))
                        .foregroundColor(Color.gray.opacity(0.6))
                        .padding(.top, 8)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 120)
            }
        }
        .navigationBarHidden(true)
        .navigationDestination(isPresented: $navigateToProfileInfo) {
            ProfileInformationView()
        }
        .alert("Sign Out", isPresented: $showSignOutAlert) {
            Button("Cancel", role: .cancel) { }
            Button("Sign Out", role: .destructive) { }
        } message: {
            Text("Are you sure you want to sign out of your CaseWise account?")
        }
    }
}

// MARK: - Reusable Profile Row
struct ProfileRowButton: View {
    let iconName: String
    let title: String
    let titleColor: Color
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10)
                        .fill(titleColor == .red ? Color.red.opacity(0.1) : Color.black)
                        .frame(width: 36, height: 36)
                    
                    Image(systemName: iconName)
                        .font(.system(size: 16))
                        .foregroundColor(titleColor == .red ? .red : .white)
                }
                
                Text(title)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(titleColor)
                
                Spacer()
                
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(Color.gray.opacity(0.35))
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
        }
    }
}

#Preview {
    NavigationStack {
        ProfileView()
    }
}
