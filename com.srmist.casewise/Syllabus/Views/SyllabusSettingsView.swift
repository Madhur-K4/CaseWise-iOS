import SwiftUI

/// Shows the saved syllabus and lets the student replace it without losing progress.
struct SyllabusSettingsView: View {
    @Environment(SyllabusStore.self) private var store
    @State private var isReplacing = false

    var body: some View {
        ZStack {
            SyllabusTheme.background.ignoresSafeArea()

            VStack(spacing: 0) {
                SyllabusHeader(title: "Syllabus")

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 16) {
                        if let loadError = store.loadError {
                            ErrorBanner(message: loadError)
                        }
                        if let syllabus = store.syllabus {
                            savedSyllabus(syllabus)
                        } else {
                            emptyState
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 24)
                }
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .sheet(isPresented: $isReplacing) {
            NavigationStack {
                SyllabusOnboardingView(mode: .replacement) { isReplacing = false }
            }
        }
    }

    @ViewBuilder
    private func savedSyllabus(_ syllabus: Syllabus) -> some View {
        SyllabusDetailsCard(syllabus: syllabus)

        VStack(spacing: 0) {
            infoRow(icon: syllabus.source.format.systemImage,
                    title: syllabus.source.originalFileName,
                    detail: "Added \(syllabus.extractedAt.formatted(date: .abbreviated, time: .omitted))")
            if let url = store.originalDocumentURL {
                Divider().padding(.leading, 56)
                ShareLink(item: url) {
                    infoRow(icon: "square.and.arrow.up", title: "Share original document", detail: nil, showsChevron: true)
                }
                .buttonStyle(.plain)
            }
        }
        .background(SyllabusTheme.card, in: .rect(cornerRadius: 14))

        Button("Replace syllabus") { isReplacing = true }
            .buttonStyle(SyllabusPrimaryButtonStyle())

        Text("Replacing your syllabus keeps your bookmarks, quiz history, streaks and study time. Case mappings carry over only for topics with identical wording.")
            .font(.caption)
            .foregroundStyle(SyllabusTheme.secondaryText)
            .frame(maxWidth: .infinity)
            .multilineTextAlignment(.center)

        SyllabusOutlineView(syllabus: syllabus, isInteractive: true)
            .padding(.top, 8)
    }

    private var emptyState: some View {
        VStack(spacing: 14) {
            Image(systemName: "doc.text.magnifyingglass")
                .font(.system(size: 44, weight: .light))
                .foregroundStyle(.secondary)
            Text("No syllabus saved")
                .font(.title3.weight(.bold))
            Text("Upload your university syllabus to organise your subjects and topics.")
                .font(.footnote)
                .foregroundStyle(SyllabusTheme.secondaryText)
                .multilineTextAlignment(.center)
            Button("Upload syllabus") { isReplacing = true }
                .buttonStyle(SyllabusPrimaryButtonStyle())
                .padding(.top, 6)
        }
        .padding(.top, 60)
        .frame(maxWidth: .infinity)
    }

    private func infoRow(icon: String, title: String, detail: String?, showsChevron: Bool = false) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.callout)
                .foregroundStyle(.white)
                .frame(width: 36, height: 36)
                .background(CaseWisePalette.primaryFill, in: .rect(cornerRadius: 10))
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(SyllabusTheme.ink)
                    .lineLimit(2)
                if let detail {
                    Text(detail).font(.caption).foregroundStyle(SyllabusTheme.secondaryText)
                }
            }
            Spacer()
            if showsChevron {
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(Color.gray.opacity(0.35))
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .contentShape(.rect)
    }
}
