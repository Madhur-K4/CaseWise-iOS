import SwiftUI
import UIKit

enum SummaryFramework: String, CaseIterable {
    case irac = "IRAC"
    case isac = "ISAC"
}

private struct CaseSummarySection: Identifiable {
    let letter: String
    let title: String
    let badgeText: String
    let content: String
    var id: String { letter + title }
}

struct StructuredCaseSummaryView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var progress: ProgressStore
    @State private var selectedFramework: SummaryFramework = .irac
    @State private var showCopyAlert = false

    let legalCase: LegalCase

    private var courtAndDate: String {
        [legalCase.court, legalCase.judgmentDate ?? String(legalCase.year), legalCase.citation]
            .compactMap { $0 }.joined(separator: " · ")
    }

    private var sections: [CaseSummarySection] {
        let issue = legalCase.issues?.joined(separator: "\n") ?? legalCase.legalIssue
        let statutes = legalCase.relevantStatutes?.joined(separator: ", ") ?? "Source record"
        let application = legalCase.application ?? "Analysis is not provided in the bundled source record."
        let conclusion = legalCase.conclusion ?? legalCase.judgment
        switch selectedFramework {
        case .irac:
            return [
                .init(letter: "I", title: "Issue", badgeText: "Question of law", content: issue),
                .init(letter: "R", title: "Rule", badgeText: statutes, content: legalCase.rule ?? legalCase.legalPrinciple),
                .init(letter: "A", title: "Application", badgeText: "Facts applied", content: application),
                .init(letter: "C", title: "Conclusion", badgeText: "Judgment / outcome", content: conclusion)
            ]
        case .isac:
            return [
                .init(letter: "I", title: "Issue", badgeText: "Question of law", content: issue),
                .init(letter: "S", title: "Statement of facts", badgeText: statutes, content: legalCase.facts),
                .init(letter: "A", title: "Analysis", badgeText: "Facts applied", content: application),
                .init(letter: "C", title: "Conclusion", badgeText: "Judgment / outcome", content: conclusion)
            ]
        }
    }

    private var summaryText: String {
        "CASEWISE SUMMARY (\(selectedFramework.rawValue))\n\(legalCase.title)\n\(courtAndDate)\n\n" +
        sections.map { "\($0.title):\n\($0.content)" }.joined(separator: "\n\n")
    }

    var body: some View {
        ZStack {
            CaseWisePalette.background.ignoresSafeArea()
            VStack(spacing: 0) {
                HStack {
                    Button { dismiss() } label: {
                        Image(systemName: "chevron.left")
                            .font(.body.weight(.medium))
                            .foregroundStyle(CaseWisePalette.accent)
                            .scaledFrame(width: 44, height: 44)
                            .background(Color.primary.opacity(0.04), in: Circle())
                    }
                    Spacer()
                    Text("Case Summary").font(.headline.weight(.bold))
                    Spacer()
                    Menu {
                        Button {
                            progress.toggleBookmark(for: legalCase.id)
                        } label: {
                            Label(progress.isBookmarked(legalCase.id) ? "Remove Bookmark" : "Bookmark Case",
                                  systemImage: progress.isBookmarked(legalCase.id) ? "bookmark.fill" : "bookmark")
                        }
                        Button {
                            progress.markCaseCompleted(legalCase.id)
                        } label: {
                            Label(progress.isCompleted(legalCase.id) ? "Case Completed" : "Mark Case as Read",
                                  systemImage: progress.isCompleted(legalCase.id) ? "checkmark.circle.fill" : "checkmark.circle")
                        }
                        Button {
                            UIPasteboard.general.string = summaryText
                            showCopyAlert = true
                        } label: { Label("Copy Summary", systemImage: "doc.on.doc") }
                        ShareLink(item: summaryText, subject: Text("\(legalCase.title) Summary")) {
                            Label("Share Summary", systemImage: "square.and.arrow.up")
                        }
                    } label: {
                        Image(systemName: "ellipsis")
                            .font(.title3.weight(.medium))
                            .foregroundStyle(CaseWisePalette.accent)
                            .scaledFrame(width: 44, height: 44)
                            .background(Color.primary.opacity(0.04), in: Circle())
                    }
                }
                .padding(.horizontal, 16).padding(.top, 12).padding(.bottom, 16)

                HStack(spacing: 4) {
                    ForEach(SummaryFramework.allCases, id: \.self) { format in
                        Button {
                            withAnimation(.easeInOut(duration: 0.18)) { selectedFramework = format }
                        } label: {
                            Text(format.rawValue)
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(selectedFramework == format ? CaseWisePalette.primaryFill : Color.secondary)
                                .frame(maxWidth: .infinity).frame(minHeight: 44)
                                .background {
                                    if selectedFramework == format {
                                        RoundedRectangle(cornerRadius: 10).fill(CaseWisePalette.card)
                                    }
                                }
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(4)
                .background(CaseWisePalette.chip, in: RoundedRectangle(cornerRadius: 20))
                .padding(.horizontal, 16).padding(.bottom, 16)

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 16) {
                        Text(legalCase.title)
                            .font(.title2.weight(.bold))
                            .foregroundStyle(.primary)
                            .fixedSize(horizontal: false, vertical: true)
                        Text(courtAndDate)
                            .font(.caption.weight(.medium))
                            .foregroundStyle(.secondary)

                        ForEach(sections) { section in
                            VStack(alignment: .leading, spacing: 8) {
                                HStack(alignment: .top, spacing: 12) {
                                    Text(section.letter)
                                        .font(.subheadline.weight(.bold))
                                        .foregroundStyle(.white)
                                        .scaledFrame(width: 28, height: 28)
                                        .background(CaseWisePalette.primaryFill, in: RoundedRectangle(cornerRadius: 8))
                                    Text(section.title).font(.callout.weight(.bold))
                                    Spacer(minLength: 4)
                                    Text(section.badgeText)
                                        .font(.caption.weight(.medium))
                                        .foregroundStyle(.secondary)
                                        .multilineTextAlignment(.trailing)
                                }
                                Text(section.content)
                                    .font(.footnote)
                                    .foregroundStyle(Color(red: 0.15, green: 0.15, blue: 0.15))
                                    
                                    .textSelection(.enabled)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            .padding(16)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(CaseWisePalette.card, in: RoundedRectangle(cornerRadius: 20))
                            .overlay(RoundedRectangle(cornerRadius: 20).stroke(CaseWisePalette.accent.opacity(0.10), lineWidth: 1))
                        }

                        if let sources = legalCase.sourceReferences, !sources.isEmpty {
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Sources").font(.headline)
                                ForEach(sources, id: \.self) { Text($0).font(.footnote).textSelection(.enabled) }
                            }
                        }
                    }
                    .padding(.horizontal, 16).padding(.bottom, 30)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .onAppear { progress.beginStudySession(category: "Case Analysis & Summaries") }
        .onDisappear { progress.endStudySession() }
        .alert("Copied to Clipboard", isPresented: $showCopyAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("The \(selectedFramework.rawValue) case summary was copied.")
        }
    }
}

#Preview {
    NavigationStack {
        StructuredCaseSummaryView(legalCase: try! CaseRepository.loadCases().first!)
            .environmentObject(ProgressStore())
    }
}
