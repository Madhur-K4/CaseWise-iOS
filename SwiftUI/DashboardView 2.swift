import Foundation
import SwiftUI

struct CasePlacard: Identifiable {
    let id = UUID()
    let category: String
    let title: String
    let subtitle: String
    let readTime: String
}

struct DashboardView: View {
    @State private var selectedTab = 0
    @State private var isAnimating = false
    @State private var showStreakSheet = false
    @State private var showStudyTimeSheet = false
    @State private var navigateToTopicDetail = false
    
    @State private var casePlacards: [CasePlacard] = [
        CasePlacard(
            category: "CONSTITUTIONAL LAW",
            title: "State of Maharashtra v.\nSalman Khan",
            subtitle: "The case that shaped the Basic Structure Doctrine.",
            readTime: "8 min read"
        ),
        CasePlacard(
            category: "CRIMINAL LAW",
            title: "Kesavananda Bharati v.\nState of Kerala",
            subtitle: "Landmark ruling defining constitutional supremacy.",
            readTime: "12 min read"
        ),
        CasePlacard(
            category: "CYBER LAW",
            title: "Shreya Singhal v.\nUnion of India",
            subtitle: "Struck down Section 66A for online free speech.",
            readTime: "6 min read"
        ),
        CasePlacard(
            category: "HUMAN RIGHTS",
            title: "DK Basu v.\nState of West Bengal",
            subtitle: "Guidelines against custodial violence & rights.",
            readTime: "10 min read"
        ),
        CasePlacard(
            category: "EVIDENCE LAW",
            title: "Anvar P.V. v.\nP.K. Basheer",
            subtitle: "Admissibility requirements for electronic evidence.",
            readTime: "7 min read"
        )
    ]
    
    var body: some View {
        ZStack(alignment: .bottom) {
            ZStack {
                Color(red: 0.95, green: 0.93, blue: 0.88)
                    .ignoresSafeArea()
                
                // Tab Selection Switcher
                if selectedTab == 0 {
                    // Home Dashboard Tab
                    ScrollView(showsIndicators: false) {
                        VStack(alignment: .leading, spacing: 20) {
                            
                            // Header with Notification Bell
                            HStack(alignment: .top) {
                                Text("Good morning,\nAanya.")
                                    .font(.system(size: 32, weight: .bold, design: .serif))
                                    .foregroundColor(Color(red: 0.1, green: 0.1, blue: 0.1))
                                    .lineSpacing(2)
                                
                                Spacer()
                                
                                Button(action: {}) {
                                    ZStack(alignment: .topTrailing) {
                                        Image(systemName: "bell")
                                            .font(.system(size: 19, weight: .medium))
                                            .foregroundColor(.black)
                                            .frame(width: 44, height: 44)
                                            .background(Color.white.opacity(0.65))
                                            .clipShape(Circle())
                                        
                                        Circle()
                                            .fill(Color.black)
                                            .frame(width: 8, height: 8)
                                            .offset(x: -10, y: 10)
                                    }
                                }
                            }
                            .padding(.top, 12)
                            
                            // Quick Stats & Streak Bar
                            HStack(spacing: 12) {
                                Button(action: {
                                    showStreakSheet = true
                                }) {
                                    HStack(spacing: 8) {
                                        Image(systemName: "flame.fill")
                                            .foregroundColor(.orange)
                                            .font(.system(size: 16))
                                        Text("7 Day Streak")
                                            .font(.system(size: 13, weight: .bold))
                                            .foregroundColor(Color(red: 0.15, green: 0.2, blue: 0.25))
                                    }
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 10)
                                    .background(Color.white)
                                    .cornerRadius(20)
                                    .shadow(color: Color.black.opacity(0.02), radius: 4, x: 0, y: 2)
                                }
                                
                                Spacer()
                                
                                Button(action: {
                                    showStudyTimeSheet = true
                                }) {
                                    HStack(spacing: 8) {
                                        Image(systemName: "clock.fill")
                                            .foregroundColor(Color(red: 0.15, green: 0.55, blue: 0.98))
                                            .font(.system(size: 14))
                                        Text("42 mins today")
                                            .font(.system(size: 13, weight: .semibold))
                                            .foregroundColor(Color(red: 0.15, green: 0.2, blue: 0.25))
                                    }
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 10)
                                    .background(Color.white)
                                    .cornerRadius(20)
                                    .shadow(color: Color.black.opacity(0.02), radius: 4, x: 0, y: 2)
                                }
                            }
                            
                            // 1. CONTINUE LEARNING SECTION
                            VStack(alignment: .leading, spacing: 8) {
                                Text("CONTINUE LEARNING")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundColor(Color.gray.opacity(0.8))
                                    .tracking(1.2)
                                
                                Button(action: {
                                    navigateToTopicDetail = true
                                }) {
                                    HStack(alignment: .top, spacing: 12) {
                                        VStack(alignment: .leading, spacing: 8) {
                                            Text("CONSTITUTIONAL LAW")
                                                .font(.system(size: 10, weight: .semibold))
                                                .foregroundColor(Color.gray.opacity(0.8))
                                                .tracking(1.0)
                                            
                                            Text("Fundamental Rights")
                                                .font(.system(size: 20, weight: .bold))
                                                .foregroundColor(Color(red: 0.1, green: 0.1, blue: 0.1))
                                            
                                            Text("Chapter 4 · 12 min left")
                                                .font(.system(size: 13, weight: .regular))
                                                .foregroundColor(Color.gray.opacity(0.75))
                                            
                                            HStack(spacing: 8) {
                                                GeometryReader { geo in
                                                    ZStack(alignment: .leading) {
                                                        Capsule()
                                                            .fill(Color.gray.opacity(0.2))
                                                            .frame(height: 6)
                                                        
                                                        Capsule()
                                                            .fill(Color.black)
                                                            .frame(width: geo.size.width * 0.75, height: 6)
                                                    }
                                                }
                                                .frame(height: 6)
                                                
                                                Text("75%")
                                                    .font(.system(size: 12, weight: .medium))
                                                    .foregroundColor(Color.gray.opacity(0.8))
                                            }
                                            .padding(.top, 4)
                                        }
                                        
                                        Spacer()
                                        
                                        VStack {
                                            Image(systemName: "book")
                                                .font(.system(size: 26, weight: .light))
                                                .foregroundColor(Color.gray.opacity(0.6))
                                            
                                            Spacer()
                                            
                                            Image(systemName: "chevron.right")
                                                .font(.system(size: 12, weight: .bold))
                                                .foregroundColor(Color(red: 0.15, green: 0.55, blue: 0.98))
                                                .frame(width: 32, height: 32)
                                                .background(Color.gray.opacity(0.12))
                                                .clipShape(Circle())
                                        }
                                    }
                                    .padding(20)
                                    .background(Color.white)
                                    .cornerRadius(18)
                                    .overlay(
                                        HStack {
                                            Rectangle()
                                                .fill(Color.black)
                                                .frame(width: 5)
                                            Spacer()
                                        }
                                            .cornerRadius(18)
                                    )
                                    .shadow(color: Color.black.opacity(0.03), radius: 8, x: 0, y: 4)
                                }
                            }
                            
                            // 2. CASE OF THE DAY
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    Text("CASE OF THE DAY")
                                        .font(.system(size: 11, weight: .bold))
                                        .foregroundColor(Color.gray.opacity(0.8))
                                        .tracking(1.2)
                                    
                                    Spacer()
                                    
                                    Text("\(casePlacards.count) cases")
                                        .font(.system(size: 12, weight: .bold))
                                        .foregroundColor(Color.gray.opacity(0.7))
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 4)
                                        .background(Color.white.opacity(0.6))
                                        .cornerRadius(10)
                                }
                                
                                ZStack {
                                    ForEach(Array(casePlacards.enumerated().reversed()), id: \.element.id) { index, placard in
                                        let isTop = (index == 0)
                                        let isSecond = (index == 1)
                                        
                                        let xOffset: CGFloat = isTop ? (isAnimating ? 35 : 0) : (isSecond ? 6 : 12)
                                        let yOffset: CGFloat = isTop ? (isAnimating ? 45 : 0) : (isSecond ? 6 : 12)
                                        let scale: CGFloat = isTop ? (isAnimating ? 1.03 : 1.0) : (isSecond ? 0.98 : 0.95)
                                        let shadowRadius: CGFloat = isTop ? (isAnimating ? 16 : 6) : 2
                                        let shadowY: CGFloat = isTop ? (isAnimating ? 12 : 3) : 1
                                        let zIndexValue: Double = isTop ? (isAnimating ? 0 : Double(casePlacards.count)) : Double(casePlacards.count - index)
                                        
                                        VStack(alignment: .leading, spacing: 12) {
                                            HStack {
                                                Text(placard.category)
                                                    .font(.system(size: 10, weight: .semibold))
                                                    .foregroundColor(Color.gray.opacity(0.8))
                                                    .tracking(1.0)
                                                
                                                Spacer()
                                                
                                                Image(systemName: "bookmark")
                                                    .font(.system(size: 16, weight: .regular))
                                                    .foregroundColor(Color.gray.opacity(0.7))
                                            }
                                            
                                            Text(placard.title)
                                                .font(.system(size: 19, weight: .bold))
                                                .foregroundColor(Color(red: 0.1, green: 0.1, blue: 0.1))
                                                .lineSpacing(2)
                                            
                                            Text(placard.subtitle)
                                                .font(.system(size: 13, weight: .regular))
                                                .foregroundColor(Color.gray.opacity(0.75))
                                                .lineSpacing(2)
                                            
                                            HStack {
                                                HStack(spacing: 6) {
                                                    Image(systemName: "clock")
                                                        .font(.system(size: 13))
                                                    Text(placard.readTime)
                                                        .font(.system(size: 13, weight: .medium))
                                                }
                                                .foregroundColor(Color.gray.opacity(0.7))
                                                
                                                Spacer()
                                                
                                                Button(action: {}) {
                                                    HStack(spacing: 6) {
                                                        Image(systemName: "chevron.right")
                                                            .font(.system(size: 10, weight: .bold))
                                                        Text("Read case")
                                                            .font(.system(size: 13, weight: .semibold))
                                                    }
                                                    .foregroundColor(.white)
                                                    .padding(.horizontal, 16)
                                                    .padding(.vertical, 9)
                                                    .background(Color.black)
                                                    .cornerRadius(20)
                                                }
                                            }
                                        }
                                        .padding(20)
                                        .background(Color.white)
                                        .cornerRadius(18)
                                        .overlay(
                                            HStack {
                                                Rectangle()
                                                    .fill(Color.black)
                                                    .frame(width: 5)
                                                Spacer()
                                            }
                                                .cornerRadius(18)
                                        )
                                        .shadow(color: Color.black.opacity(isTop ? 0.12 : 0.03), radius: shadowRadius, x: 0, y: shadowY)
                                        .scaleEffect(scale)
                                        .offset(x: xOffset, y: yOffset)
                                        .zIndex(zIndexValue)
                                        .onTapGesture {
                                            guard isTop && !isAnimating else { return }
                                            
                                            withAnimation(.easeInOut(duration: 0.28)) {
                                                isAnimating = true
                                            }
                                            
                                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.28) {
                                                let movedCard = casePlacards.removeFirst()
                                                casePlacards.append(movedCard)
                                                isAnimating = false
                                            }
                                        }
                                    }
                                }
                                .frame(height: 200)
                            }
                            
                            // 3. RECOMMENDED PRACTICE SECTION
                            VStack(alignment: .leading, spacing: 10) {
                                Text("RECOMMENDED PRACTICE")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundColor(Color.gray.opacity(0.8))
                                    .tracking(1.2)
                                
                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 12) {
                                        PracticeCard(title: "Mock Quiz", subtitle: "15 Questions", icon: "brain.head.profile", color: Color(red: 0.15, green: 0.55, blue: 0.98))
                                        PracticeCard(title: "Flashcards", subtitle: "Legal Terms", icon: "square.stack.3d.up", color: Color.orange)
                                        PracticeCard(title: "Landmarks", subtitle: "20 Cases", icon: "building.columns", color: Color.purple)
                                    }
                                }
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.bottom, 100)
                    }
                } else if selectedTab == 1 {
                    // Cases Tab
                    LatestCasesView()
                } else if selectedTab == 2 {
                    // Study Tab
                    StudyView()
                } else {
                    // Profile Tab Fallback
                    ProfileView()
                }
            }
        }
        
        // Custom Floating Bottom Navigation Bar
        CustomTabBar(selectedTab: $selectedTab)
            .padding(.horizontal, 20)
            .padding(.bottom, 8)
        
        
            .navigationBarHidden(true)
            .navigationDestination(isPresented: $navigateToTopicDetail) {
                TopicDetailView()
            }
            .sheet(isPresented: $showStreakSheet) {
                StreakDetailView()
                    .presentationDetents([.medium, .large])
                    .presentationCornerRadius(32)
            }
            .sheet(isPresented: $showStudyTimeSheet) {
                StudyTimeDetailView()
                    .presentationDetents([.medium])
                    .presentationCornerRadius(32)
            }
    }
    
    
    // MARK: - Recommended Practice Card Widget
    struct PracticeCard: View {
        let title: String
        let subtitle: String
        let icon: String
        let color: Color
        
        var body: some View {
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(color.opacity(0.12))
                        .frame(width: 40, height: 40)
                    
                    Image(systemName: icon)
                        .font(.system(size: 18))
                        .foregroundColor(color)
                }
                
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(Color(red: 0.1, green: 0.1, blue: 0.1))
                    
                    Text(subtitle)
                        .font(.system(size: 12, weight: .regular))
                        .foregroundColor(Color.gray.opacity(0.75))
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(Color.white)
            .cornerRadius(16)
            .shadow(color: Color.black.opacity(0.02), radius: 4, x: 0, y: 2)
        }
    }
    
    // MARK: - Floating Bottom Navigation Bar
    struct CustomTabBar: View {
        @Binding var selectedTab: Int
        
        var body: some View {
            HStack(spacing: 0) {
                TabBarItem(icon: "house.fill", title: "Home", isSelected: selectedTab == 0) {
                    selectedTab = 0
                }
                TabBarItem(icon: "doc.text.magnifyingglass", title: "Cases", isSelected: selectedTab == 1) {
                    selectedTab = 1
                }
                TabBarItem(icon: "book.fill", title: "Study", isSelected: selectedTab == 2) {
                    selectedTab = 2
                }
                TabBarItem(icon: "person.crop.circle.fill", title: "Profile", isSelected: selectedTab == 3) {
                    selectedTab = 3
                }
            }
            .padding(.vertical, 6)
            .padding(.horizontal, 8)
            .background(Color(red: 0.92, green: 0.89, blue: 0.83))
            .cornerRadius(32)
            .shadow(color: Color.black.opacity(0.06), radius: 10, x: 0, y: 4)
        }
    }
    
    struct TabBarItem: View {
        let icon: String
        let title: String
        let isSelected: Bool
        let action: () -> Void
        
        var body: some View {
            Button(action: action) {
                HStack(spacing: 6) {
                    Image(systemName: icon)
                        .font(.system(size: 16, weight: .medium))
                    
                    if isSelected {
                        Text(title)
                            .font(.system(size: 12, weight: .bold))
                    }
                }
                .foregroundColor(isSelected ? Color(red: 0.15, green: 0.55, blue: 0.98) : Color.black.opacity(0.7))
                .frame(maxWidth: .infinity)
                .frame(height: 44)
                .background(isSelected ? Color.gray.opacity(0.18) : Color.clear)
                .cornerRadius(22)
            }
        }
    }
}

#Preview {
    DashboardView()
}
