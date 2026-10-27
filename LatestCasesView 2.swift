import Foundation
import SwiftUI

struct LegalCaseItem: Identifiable, Hashable {
    let id = UUID()
    let court: String
    let status: String
    let isClosed: Bool
    let title: String
    let subtitle: String
    let date: String
    let rawDate: Date
    let isSyllabus: Bool
}

enum SortOption: String, CaseIterable, Identifiable {
    case mostRecent = "Most recent"
    case oldestFirst = "Oldest first"
    case alphabetical = "Alphabetical (A-Z)"
    
    var id: String { self.rawValue }
}

struct LatestCasesView: View {
    @State private var searchText = ""
    @State private var selectedFilter = "All"
    @State private var selectedSortOption: SortOption = .mostRecent
    @State private var showFilterSheet = false
    @State private var statusFilterOnly: String = "All"
    @State private var selectedCaseForSummary: LegalCaseItem? = nil
    
    let filters = ["All", "Supreme Court", "High Court", "Syllabus", "Closed"]
    
    let cases: [LegalCaseItem] = [
        LegalCaseItem(
            court: "Supreme Court",
            status: "Ongoing",
            isClosed: false,
            title: "State of Maharashtra v.\nSalman Khan",
            subtitle: "Constitutional law · Article 200",
            date: "12 Oct 2026",
            rawDate: Calendar.current.date(from: DateComponents(year: 2026, month: 10, day: 12))!,
            isSyllabus: true
        ),
        LegalCaseItem(
            court: "Supreme Court",
            status: "Ongoing",
            isClosed: false,
            title: "X v. Union of India",
            subtitle: "Right to Privacy · Articles 14, 21",
            date: "10 Oct 2026",
            rawDate: Calendar.current.date(from: DateComponents(year: 2026, month: 10, day: 10))!,
            isSyllabus: true
        ),
        LegalCaseItem(
            court: "Delhi High Court",
            status: "Ongoing",
            isClosed: false,
            title: "A. Sharma v. State (NCT of\nDelhi)",
            subtitle: "Criminal law · Bail · Section 439",
            date: "9 Oct 2026",
            rawDate: Calendar.current.date(from: DateComponents(year: 2026, month: 10, day: 9))!,
            isSyllabus: false
        ),
        LegalCaseItem(
            court: "Supreme Court",
            status: "Closed",
            isClosed: true,
            title: "Electoral Bond Scheme v. Union\nof India",
            subtitle: "Constitutional law · Right to Information",
            date: "15 Feb 2026",
            rawDate: Calendar.current.date(from: DateComponents(year: 2026, month: 2, day: 15))!,
            isSyllabus: true
        ),
        LegalCaseItem(
            court: "Bombay High Court",
            status: "Ongoing",
            isClosed: false,
            title: "K. R. Vijay v. State of Maharashtra",
            subtitle: "Property & Environmental Law · Coastal Regulation",
            date: "4 Sep 2026",
            rawDate: Calendar.current.date(from: DateComponents(year: 2026, month: 9, day: 4))!,
            isSyllabus: false
        ),
        LegalCaseItem(
            court: "Supreme Court",
            status: "Closed",
            isClosed: true,
            title: "Shreya Singhal v. Union of India",
            subtitle: "Cyber Law · IT Act Section 66A · Freedom of Speech",
            date: "24 Mar 2015",
            rawDate: Calendar.current.date(from: DateComponents(year: 2015, month: 3, day: 24))!,
            isSyllabus: true
        )
    ]
    
    private var filteredAndSortedCases: [LegalCaseItem] {
        var result = cases
        
        if !searchText.isEmpty {
            result = result.filter { item in
                item.title.localizedCaseInsensitiveContains(searchText) ||
                item.subtitle.localizedCaseInsensitiveContains(searchText) ||
                item.court.localizedCaseInsensitiveContains(searchText)
            }
        }
        
        switch selectedFilter {
        case "Supreme Court":
            result = result.filter { $0.court == "Supreme Court" }
        case "High Court":
            result = result.filter { $0.court.contains("High Court") }
        case "Syllabus":
            result = result.filter { $0.isSyllabus }
        case "Closed":
            result = result.filter { $0.isClosed }
        default:
            break
        }
        
        if statusFilterOnly == "Ongoing" {
            result = result.filter { !$0.isClosed }
        } else if statusFilterOnly == "Closed" {
            result = result.filter { $0.isClosed }
        }
        
        switch selectedSortOption {
        case .mostRecent:
            result.sort { $0.rawDate > $1.rawDate }
        case .oldestFirst:
            result.sort { $0.rawDate < $1.rawDate }
        case .alphabetical:
            result.sort { $0.title < $1.title }
        }
        
        return result
    }
    
    var body: some View {
        ZStack {
            Color(red: 0.95, green: 0.93, blue: 0.88)
                .ignoresSafeArea()
            
            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    
                    // Header
                    HStack(alignment: .center) {
                        Text("Latest Cases")
                            .font(.system(size: 30, weight: .bold, design: .serif))
                            .foregroundColor(Color(red: 0.1, green: 0.1, blue: 0.1))
                        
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
                    
                    // Search Bar
                    HStack(spacing: 10) {
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundColor(Color.gray.opacity(0.7))
                        
                        TextField("Search cases, keywords, parties...", text: $searchText)
                            .font(.system(size: 14))
                            .foregroundColor(Color(red: 0.1, green: 0.1, blue: 0.1))
                        
                        if !searchText.isEmpty {
                            Button(action: {
                                searchText = ""
                            }) {
                                Image(systemName: "xmark.circle.fill")
                                    .font(.system(size: 16))
                                    .foregroundColor(Color.gray.opacity(0.6))
                            }
                        }
                        
                        Button(action: {
                            showFilterSheet = true
                        }) {
                            Image(systemName: "slider.horizontal.3")
                                .font(.system(size: 16, weight: .medium))
                                .foregroundColor(statusFilterOnly == "All" ? Color.black.opacity(0.7) : Color(red: 0.15, green: 0.55, blue: 0.98))
                        }
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 12)
                    .background(Color(red: 0.91, green: 0.88, blue: 0.82))
                    .cornerRadius(22)
                    
                    // Category Filter Pills
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(filters, id: \.self) { filter in
                                let isSelected = selectedFilter == filter
                                
                                Button(action: {
                                    withAnimation(.spring(response: 0.25, dampingFraction: 0.7)) {
                                        selectedFilter = filter
                                    }
                                }) {
                                    Text(filter)
                                        .font(.system(size: 12, weight: isSelected ? .bold : .medium))
                                        .foregroundColor(isSelected ? .white : Color(red: 0.15, green: 0.15, blue: 0.15))
                                        .padding(.horizontal, 16)
                                        .padding(.vertical, 8)
                                        .background(isSelected ? Color.black : Color(red: 0.91, green: 0.88, blue: 0.82))
                                        .cornerRadius(18)
                                }
                            }
                        }
                    }
                    
                    // Subheader & Sorting Menu
                    HStack {
                        Text("Latest Cases")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(Color(red: 0.1, green: 0.1, blue: 0.1))
                        
                        Spacer()
                        
                        Menu {
                            ForEach(SortOption.allCases) { option in
                                Button(action: {
                                    withAnimation {
                                        selectedSortOption = option
                                    }
                                }) {
                                    HStack {
                                        Text(option.rawValue)
                                        if selectedSortOption == option {
                                            Image(systemName: "checkmark")
                                        }
                                    }
                                }
                            }
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: "chevron.down")
                                    .font(.system(size: 11, weight: .bold))
                                Text(selectedSortOption.rawValue)
                                    .font(.system(size: 13, weight: .semibold))
                            }
                            .foregroundColor(Color(red: 0.15, green: 0.55, blue: 0.98))
                        }
                    }
                    .padding(.top, 4)
                    
                    // Case Cards Container
                    if filteredAndSortedCases.isEmpty {
                        VStack(spacing: 8) {
                            Image(systemName: "doc.text.magnifyingglass")
                                .font(.system(size: 36))
                                .foregroundColor(Color.gray.opacity(0.5))
                                .padding(.top, 40)
                            
                            Text("No cases found")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundColor(Color.gray)
                        }
                        .frame(maxWidth: .infinity)
                    } else {
                        VStack(spacing: 12) {
                            ForEach(filteredAndSortedCases) { item in
                                Button(action: {
                                    selectedCaseForSummary = item
                                }) {
                                    VStack(alignment: .leading, spacing: 10) {
                                        HStack {
                                            Text(item.court)
                                                .font(.system(size: 11, weight: .medium))
                                                .foregroundColor(Color.black.opacity(0.75))
                                                .padding(.horizontal, 10)
                                                .padding(.vertical, 4)
                                                .background(Color.gray.opacity(0.12))
                                                .cornerRadius(8)
                                            
                                            Spacer()
                                            
                                            HStack(spacing: 4) {
                                                Circle()
                                                    .fill(item.isClosed ? Color(red: 0.15, green: 0.65, blue: 0.35) : Color.orange)
                                                    .frame(width: 6, height: 6)
                                                
                                                Text(item.status)
                                                    .font(.system(size: 11, weight: .semibold))
                                                    .foregroundColor(item.isClosed ? Color(red: 0.15, green: 0.65, blue: 0.35) : Color.orange)
                                            }
                                            .padding(.horizontal, 8)
                                            .padding(.vertical, 4)
                                            .background(item.isClosed ? Color(red: 0.85, green: 0.95, blue: 0.88) : Color.orange.opacity(0.12))
                                            .cornerRadius(10)
                                        }
                                        
                                        HStack(alignment: .center) {
                                            VStack(alignment: .leading, spacing: 4) {
                                                Text(item.title)
                                                    .font(.system(size: 16, weight: .bold))
                                                    .foregroundColor(Color(red: 0.1, green: 0.1, blue: 0.1))
                                                    .multilineTextAlignment(.leading)
                                                    .lineSpacing(2)
                                                
                                                Text(item.subtitle)
                                                    .font(.system(size: 12, weight: .regular))
                                                    .foregroundColor(Color.gray.opacity(0.75))
                                                
                                                Text(item.date)
                                                    .font(.system(size: 11, weight: .regular))
                                                    .foregroundColor(Color.gray.opacity(0.6))
                                                    .padding(.top, 2)
                                            }
                                            
                                            Spacer()
                                            
                                            Image(systemName: "chevron.right")
                                                .font(.system(size: 13, weight: .semibold))
                                                .foregroundColor(Color.gray.opacity(0.4))
                                        }
                                    }
                                    .padding(16)
                                    .background(Color.white)
                                    .cornerRadius(16)
                                    .shadow(color: Color.black.opacity(0.02), radius: 6, x: 0, y: 2)
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 120)
            }
        }
        .navigationBarHidden(true)
        .navigationDestination(item: $selectedCaseForSummary) { selectedCase in
            CaseSummaryView(
                caseTitle: selectedCase.title,
                courtAndDate: "\(selectedCase.court) · \(selectedCase.date)"
            )
        }
        .sheet(isPresented: $showFilterSheet) {
            ZStack {
                Color(red: 0.95, green: 0.93, blue: 0.88)
                    .ignoresSafeArea()
                
                VStack(alignment: .leading, spacing: 20) {
                    Capsule()
                        .fill(Color.gray.opacity(0.35))
                        .frame(width: 38, height: 5)
                        .frame(maxWidth: .infinity)
                        .padding(.top, 12)
                    
                    Text("Filter Cases")
                        .font(.system(size: 22, weight: .bold))
                        .foregroundColor(Color(red: 0.1, green: 0.1, blue: 0.1))
                    
                    VStack(alignment: .leading, spacing: 10) {
                        Text("CASE STATUS")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(Color.gray.opacity(0.7))
                            .tracking(1.0)
                        
                        ForEach(["All", "Ongoing", "Closed"], id: \.self) { statusOption in
                            Button(action: {
                                statusFilterOnly = statusOption
                                showFilterSheet = false
                            }) {
                                HStack {
                                    Text(statusOption)
                                        .font(.system(size: 16, weight: .medium))
                                        .foregroundColor(Color(red: 0.1, green: 0.1, blue: 0.1))
                                    
                                    Spacer()
                                    
                                    if statusFilterOnly == statusOption {
                                        Image(systemName: "checkmark")
                                            .foregroundColor(Color(red: 0.15, green: 0.55, blue: 0.98))
                                    }
                                }
                                .padding(.vertical, 12)
                            }
                            
                            if statusOption != "Closed" {
                                Divider()
                            }
                        }
                    }
                    .padding(16)
                    .background(Color.white)
                    .cornerRadius(16)
                    
                    Spacer()
                }
                .padding(.horizontal, 24)
            }
            .presentationDetents([.height(280)])
            .presentationCornerRadius(32)
        }
    }
}

#Preview {
    LatestCasesView()
}
