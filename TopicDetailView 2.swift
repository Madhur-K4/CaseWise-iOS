import SwiftUI

struct TopicDetailView: View {
    @EnvironmentObject private var progress: ProgressStore
    @Environment(\.dismiss) private var dismiss
    @State private var cases: [LegalCase] = []
    @State private var errorMessage: String?
    @State private var showAll = false
    private let previewCount = 5

    var topicName: String = "Criminal Law"
    /// Matches the broad category or one of the statute-based subjects, unread cases first.
    private var topicCases: [LegalCase] {
        cases.filter { $0.belongs(toTopic: topicName) }
            .sorted { !progress.isCompleted($0.id) && progress.isCompleted($1.id) }
    }
    private var completedCount: Int { topicCases.filter { progress.isCompleted($0.id) }.count }

    var body: some View {
        ZStack {
            CaseWisePalette.background.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {

                    VStack(alignment: .leading, spacing: 8) {
                        Text(topicName).font(.title.weight(.bold)).foregroundStyle(.primary)
                        Text("Cases and questions linked to the bundled \(topicName) content.")
                            .font(.subheadline).foregroundStyle(.secondary)
                    }

                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Image(systemName: "doc.text.fill").foregroundStyle(CaseWisePalette.accent)
                            Text("\(topicCases.count) bundled cases").font(.footnote.weight(.semibold))
                            Spacer()
                            Text("\(completedCount)/\(topicCases.count) read").font(.caption.weight(.medium)).foregroundStyle(.secondary)
                        }
                        GeometryReader { proxy in
                            ZStack(alignment: .leading) {
                                Capsule().fill(Color.gray.opacity(0.2)).frame(height: 5)
                                Capsule().fill(CaseWisePalette.accent).frame(width: proxy.size.width * (topicCases.isEmpty ? 0 : CGFloat(completedCount) / CGFloat(topicCases.count)), height: 5)
                            }
                        }.frame(height: 5)
                    }.padding(16).background(CaseWisePalette.card, in: RoundedRectangle(cornerRadius: 20))

                    HStack {
                        Text("Cases in this topic").font(.headline.weight(.bold))
                        Spacer()
                        NavigationLink { CaseListView(initialTopic: topicName) } label: {
                            Text("All cases")
                        }
                        .buttonStyle(TextLinkButtonStyle())
                        NavigationLink { SubjectWiseQuizSelectionView(initialTopic: topicName) } label: {
                            HStack(spacing: 4) { Text("Practice"); Image(systemName: "chevron.right") }
                        }
                        .buttonStyle(TextLinkButtonStyle())
                    }

                    if let errorMessage {
                        ContentUnavailableView("Unable to Load Topic", systemImage: "exclamationmark.triangle", description: Text(errorMessage))
                    } else if topicCases.isEmpty {
                        ContentUnavailableView("No Bundled Cases", systemImage: "text.book.closed", description: Text("No case records are currently assigned to this topic."))
                    } else {
                        ForEach(showAll ? topicCases : Array(topicCases.prefix(previewCount))) { item in
                            NavigationLink { CaseStudyView(legalCase: item) } label: {
                                HStack(spacing: 12) {
                                    Image(systemName: progress.isCompleted(item.id) ? "checkmark.circle.fill" : "doc.text")
                                        .font(.title2)
                                        .foregroundStyle(progress.isCompleted(item.id) ? Color.green : CaseWisePalette.accent)
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(item.title).font(.subheadline.weight(.bold)).foregroundStyle(.primary)
                                            .multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
                                        Text("\(String(item.year)) · \(item.displayCategory)").font(.caption).foregroundStyle(.secondary)
                                        Text(item.summary ?? item.legalPrinciple).font(.caption).foregroundStyle(.secondary).lineLimit(2).multilineTextAlignment(.leading)
                                    }
                                    Spacer(minLength: 0)
                                    Image(systemName: "chevron.right").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                                }
                                .padding(16).background(CaseWisePalette.card, in: RoundedRectangle(cornerRadius: 20))
                            }.buttonStyle(.plain)
                        }
                        if topicCases.count > previewCount {
                            Button(showAll ? "Show Fewer" : "Show All \(topicCases.count) Cases") {
                                withAnimation(.snappy) { showAll.toggle() }
                            }
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .buttonStyle(.borderless)
                            .tint(CaseWisePalette.accent)
                        }
                    }
                }.padding(16).padding(.bottom, 24)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .navigationTitle("Topic Details")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            do { cases = try CaseRepository.loadCases() }
            catch { errorMessage = error.localizedDescription }
        }
    }
}

#Preview {
    NavigationStack { TopicDetailView().environmentObject(ProgressStore()) }
}
