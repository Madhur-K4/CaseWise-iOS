import SwiftUI

/// Shows which of the student's syllabus topics a case is mapped to, and lets them review it.
struct CaseSyllabusSection: View {
    @Environment(SyllabusStore.self) private var store
    @State private var isReviewing = false
    let legalCase: LegalCase

    var body: some View {
        if store.syllabus != nil {
            let locations = store.topicLocations(forCase: legalCase.id)
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .firstTextBaseline) {
                    Text("Your syllabus").font(.callout.weight(.bold))
                    Spacer()
                    Button(locations.isEmpty ? "Map to syllabus topic" : "Edit") { isReviewing = true }
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(SyllabusTheme.accent)
                }
                if locations.isEmpty {
                    Text("No topic in your syllabus covers this case. You can add one by hand.")
                        .font(.footnote).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                } else {
                    ForEach(locations) { location in
                        NavigationLink { SyllabusTopicDetailView(location: location) } label: {
                            HStack(spacing: 8) {
                                Image(systemName: "checkmark.seal.fill").foregroundStyle(SyllabusTheme.success)
                                Text(location.path).font(.footnote).foregroundStyle(.primary)
                                    .multilineTextAlignment(.leading)
                                Spacer(minLength: 0)
                                Image(systemName: "chevron.right").font(.caption2.weight(.semibold)).foregroundStyle(.secondary)
                            }
                            .contentShape(.rect)
                        }
                        .buttonStyle(.plain)
                    }
                }
                if let error = store.mappingError {
                    Text(error).font(.caption).foregroundStyle(.red)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(15)
            .background(CaseWisePalette.card, in: RoundedRectangle(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.blue.opacity(0.10), lineWidth: 1))
            .sheet(isPresented: $isReviewing) {
                CaseTopicMappingSheet(legalCase: legalCase)
            }
        }
    }
}

/// Lets the student confirm the topics of their own syllabus that a case covers.
struct CaseTopicMappingSheet: View {
    @Environment(SyllabusStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let legalCase: LegalCase

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Text(legalCase.title).font(.headline)
                } footer: {
                    Text("Cases are mapped to related topics automatically. Tick or untick topics to adjust them.")
                }

                let locations = store.syllabus?.topicLocations ?? []
                let suggested = Set(CaseTopicSuggester.suggestions(for: legalCase, in: locations).map(\.id))

                ForEach(groupedByUnit(locations), id: \.id) { group in
                    Section {
                        ForEach(group.locations) { location in
                            topicRow(location, isSuggested: suggested.contains(location.id))
                        }
                    } header: {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(group.subjectTitle)
                            if let unit = group.unitTitle { Text(unit).font(.caption2) }
                        }
                    }
                }
            }
            .navigationTitle("Map to syllabus")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
        }
    }

    private func topicRow(_ location: SyllabusTopicLocation, isSuggested: Bool) -> some View {
        let isMapped = store.isCase(legalCase.id, mappedTo: location.topic.id)
        return Button {
            if isMapped { store.unmapCase(legalCase.id, from: location.topic.id) }
            else { store.mapCase(legalCase.id, to: location) }
        } label: {
            HStack(spacing: 12) {
                Image(systemName: isMapped ? "checkmark.square.fill" : "square")
                    .font(.title3)
                    .foregroundStyle(isMapped ? CaseWisePalette.ink : Color.gray.opacity(0.5))
                Text(location.topic.title).foregroundStyle(.primary).multilineTextAlignment(.leading)
                Spacer(minLength: 4)
                if isSuggested && !isMapped {
                    Text("Suggested")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(SyllabusTheme.accent)
                        .padding(.horizontal, 7).padding(.vertical, 3)
                        .background(SyllabusTheme.accent.opacity(0.12), in: Capsule())
                }
            }
        }
        .accessibilityValue(isMapped ? "Mapped" : "Not mapped")
    }

    private struct UnitGroup {
        let id: UUID
        let subjectTitle: String
        let unitTitle: String?
        var locations: [SyllabusTopicLocation]
    }

    /// Groups topics by unit while keeping the uploaded syllabus order.
    private func groupedByUnit(_ locations: [SyllabusTopicLocation]) -> [UnitGroup] {
        var groups: [UnitGroup] = []
        for location in locations {
            if groups.last?.id == location.unit.id {
                groups[groups.count - 1].locations.append(location)
            } else {
                groups.append(UnitGroup(id: location.unit.id, subjectTitle: location.subjectTitle,
                                        unitTitle: location.unitTitle, locations: [location]))
            }
        }
        return groups
    }
}
