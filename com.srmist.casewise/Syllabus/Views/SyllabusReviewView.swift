import SwiftUI

/// Step two of onboarding: confirm the extracted hierarchy before it is saved.
struct SyllabusReviewView: View {
    let item: SyllabusReviewItem
    let mode: SyllabusOnboardingMode
    let onFinished: () -> Void

    @Environment(SyllabusStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var isSaving = false
    @State private var errorMessage: String?

    private var syllabus: Syllabus { item.syllabus }

    private var foundSummary: String {
        let subjects = syllabus.subjects.count
        let subjectText = subjects == 1 ? "1 subject" : "\(subjects) subjects"
        switch syllabus.namedSemesterCount {
        case 0: return "We found \(subjectText)."
        case 1: return "We found \(subjectText) in 1 semester."
        case let semesters: return "We found \(subjectText) across \(semesters) semesters."
        }
    }

    var body: some View {
        ZStack {
            SyllabusTheme.background.ignoresSafeArea()

            VStack(spacing: 0) {
                SyllabusHeader(title: "Review syllabus")

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 16) {
                        sourceCard
                        summaryBanner
                        if syllabus.source.extractionMethod != .embeddedText {
                            recognitionNotice
                        }
                        SyllabusDetailsCard(syllabus: syllabus)
                        SyllabusOutlineView(syllabus: syllabus)
                            .padding(.top, 4)
                        if let errorMessage { ErrorBanner(message: errorMessage) }
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 20)
                }

                VStack(spacing: 8) {
                    Button(action: save) {
                        if isSaving {
                            ProgressView().tint(.white)
                        } else {
                            Text(mode == .firstRun ? "Continue" : "Replace syllabus")
                        }
                    }
                    .buttonStyle(SyllabusPrimaryButtonStyle())
                    .disabled(isSaving)

                    Button("Choose a different file") { dismiss() }
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(SyllabusTheme.accent)
                        .disabled(isSaving)
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 12)
            }
        }
        .toolbar(.hidden, for: .navigationBar)
    }

    private var sourceCard: some View {
        HStack(spacing: 12) {
            Image(systemName: syllabus.source.format.systemImage)
                .font(.title3)
                .foregroundStyle(.red.opacity(0.8))
                .frame(width: 38, height: 44)
                .background(Color.red.opacity(0.1), in: .rect(cornerRadius: 8))
            VStack(alignment: .leading, spacing: 3) {
                Text(syllabus.programme ?? syllabus.source.originalFileName)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(SyllabusTheme.ink)
                    .lineLimit(2)
                Text([syllabus.university, syllabus.source.originalFileName]
                        .compactMap(\.self).joined(separator: " · "))
                    .font(.caption)
                    .foregroundStyle(SyllabusTheme.secondaryText)
                    .lineLimit(2)
            }
            Spacer()
        }
        .padding(14)
        .background(SyllabusTheme.card, in: .rect(cornerRadius: 14))
    }

    private var summaryBanner: some View {
        HStack(spacing: 12) {
            Image(systemName: "checkmark.circle.fill")
                .font(.title)
                .foregroundStyle(SyllabusTheme.success)
            VStack(alignment: .leading, spacing: 2) {
                Text(foundSummary)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(SyllabusTheme.successText)
                Text("Please review and confirm.")
                    .font(.footnote)
                    .foregroundStyle(SyllabusTheme.secondaryText)
            }
            Spacer()
        }
        .padding(14)
        .background(SyllabusTheme.mutedCard, in: .rect(cornerRadius: 14))
        .accessibilityElement(children: .combine)
    }

    private var recognitionNotice: some View {
        Label("Some pages were read with on-device text recognition. Check names and spellings against your document.",
              systemImage: "text.viewfinder")
            .font(.caption)
            .foregroundStyle(SyllabusTheme.ink)
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(SyllabusTheme.card.opacity(0.6), in: .rect(cornerRadius: 12))
    }

    private func save() {
        isSaving = true
        errorMessage = nil
        Task {
            defer { isSaving = false }
            do {
                try await store.save(syllabus, original: item.document)
                // First run: the root view switches to Home once onboarding is complete.
                if mode == .replacement { onFinished() }
            } catch {
                errorMessage = "Your syllabus couldn't be saved. \(error.localizedDescription)"
            }
        }
    }
}
