import SwiftUI

private struct DailyStudyCategory: Identifiable {
    let title: String
    let seconds: Int
    let icon: String
    var id: String { title }
    var minutes: Int { seconds / 60 }
}

struct StudyTimeDetailView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var progress: ProgressStore

    private var categories: [DailyStudyCategory] {
        progress.todayStudySecondsByCategory
            .filter { $0.value > 0 }
            .map { title, seconds in
                DailyStudyCategory(title: title, seconds: seconds, icon: icon(for: title))
            }
            .sorted { $0.seconds > $1.seconds }
    }
    private var totalSeconds: Int { categories.reduce(0) { $0 + $1.seconds } }

    var body: some View {
        ZStack {
            CaseWisePalette.background.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    HStack {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Today's Activity").font(.title.weight(.bold))
                            Text("Study time recorded on this device.")
                                .font(.subheadline).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Button { dismiss() } label: { Image(systemName: "xmark.circle.fill").font(.title).foregroundStyle(.tertiary) }
                    }

                    VStack(alignment: .leading, spacing: 12) {
                        Text("TOTAL STUDY TIME").font(.caption2.weight(.bold)).tracking(1).foregroundStyle(.secondary)
                        HStack(alignment: .firstTextBaseline, spacing: 5) {
                            Text(duration(totalSeconds)).font(.system(.largeTitle, design: .rounded, weight: .bold))
                            Text("today").font(.subheadline.weight(.medium)).foregroundStyle(.secondary)
                            Spacer()
                            Image(systemName: "clock.fill").font(.title2).foregroundStyle(CaseWisePalette.accent)
                        }
                        if !categories.isEmpty {
                            GeometryReader { proxy in
                                HStack(spacing: 3) {
                                    ForEach(categories) { item in
                                        Capsule().fill(Color(red: 0.15, green: 0.55, blue: 0.55))
                                            .frame(width: proxy.size.width * CGFloat(item.seconds) / CGFloat(max(1, totalSeconds)))
                                    }
                                }
                            }.frame(height: 7)
                        }
                    }.padding(18).background(CaseWisePalette.card, in: RoundedRectangle(cornerRadius: 18))

                    VStack(alignment: .leading, spacing: 12) {
                        Text("ACTIVITY DETAILS").font(.caption2.weight(.bold)).tracking(1).foregroundStyle(.secondary)
                        if categories.isEmpty {
                            Text("No timed study sessions have been recorded today. Open a case study or quiz and your active time will appear here when you leave that screen.")
                                .font(.subheadline).foregroundStyle(.secondary).lineSpacing(3)
                                .padding(16).frame(maxWidth: .infinity, alignment: .leading)
                                .background(CaseWisePalette.card, in: RoundedRectangle(cornerRadius: 16))
                        } else {
                            ForEach(categories) { item in
                                HStack(spacing: 12) {
                                    Image(systemName: item.icon).font(.body).foregroundStyle(CaseWisePalette.accent)
                                        .frame(width: 40, height: 40).background(Color.blue.opacity(0.08), in: Circle())
                                    Text(item.title).font(.subheadline.weight(.semibold))
                                    Spacer()
                                    Text(duration(item.seconds)).font(.subheadline.weight(.bold))
                                }.padding(14).background(CaseWisePalette.card, in: RoundedRectangle(cornerRadius: 15))
                            }
                        }
                    }
                }.padding(20).padding(.top, 8)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .toolbar(.hidden, for: .navigationBar)
    }

    private func icon(for category: String) -> String {
        switch category {
        case "Quiz & Practice": return "brain.head.profile"
        case "Case Analysis & Summaries": return "doc.text.magnifyingglass"
        default: return "book"
        }
    }

    private func duration(_ seconds: Int) -> String {
        let minutes = seconds / 60
        if minutes < 1 { return "\(seconds)s" }
        if minutes < 60 { return "\(minutes) min" }
        return "\(minutes / 60)h \(minutes % 60)m"
    }
}

#Preview {
    NavigationStack { StudyTimeDetailView().environmentObject(ProgressStore()) }
}
