import NaturalLanguage
import SwiftUI

/// The IRAC / ISAC frameworks a case can be read through.
enum CaseAnalysisFramework: String, CaseIterable, Identifiable {
    case irac = "IRAC"
    case isac = "ISAC"
    var id: String { rawValue }
}

/// One step of a framework, e.g. the "R" of IRAC.
struct CaseAnalysisStep: Identifiable {
    enum Body {
        /// Separate points, e.g. the issues before the court.
        case points([String])
        /// Running text, shown as a key sentence followed by bullets.
        case prose(String)
        /// Statutory provisions, grouped by Act. An optional prose note leads.
        case statutes(note: String?, [StatuteReference])
        /// The record has nothing verified for this step.
        case unavailable
    }

    let letter: String
    let title: String
    let subtitle: String
    let symbol: String
    let body: Body
    var id: String { letter + title }

    /// `aiDraft`, when present, supplies every field instead of the statically-authored ones —
    /// the AI summary is generated from the same case text, so both frameworks still stay
    /// consistent with each other. Structured statute references still come from the case's own
    /// `relevantStatutes`, never from the AI's text, so citations stay tied to verified data.
    static func steps(for legalCase: LegalCase, framework: CaseAnalysisFramework,
                       aiDraft: GeneratedCaseSummary? = nil) -> [CaseAnalysisStep] {
        let issue: Body = aiDraft.map { .points($0.issues) } ?? legalCase.issues.map { .points($0) } ?? .prose(legalCase.legalIssue)
        let application: Body = (aiDraft?.application ?? legalCase.application).map { .prose($0) } ?? .unavailable
        let issueStep = CaseAnalysisStep(letter: "I", title: "Issue", subtitle: "Question of law", symbol: "questionmark.bubble", body: issue)
        let applicationStep = CaseAnalysisStep(letter: "A", title: "Application", subtitle: "Facts applied", symbol: "arrow.triangle.branch", body: application)
        let conclusionStep = CaseAnalysisStep(letter: "C", title: "Conclusion", subtitle: "Outcome", symbol: "checkmark.seal",
                                              body: .prose(aiDraft?.conclusion ?? legalCase.conclusion ?? legalCase.judgment))
        switch framework {
        case .irac:
            let rule = CaseAnalysisStep(letter: "R", title: "Rule", subtitle: "Legal test", symbol: "scalemass",
                                        body: .prose(aiDraft?.rule ?? legalCase.rule ?? legalCase.legalPrinciple))
            return [issueStep, rule, applicationStep, conclusionStep]
        case .isac:
            let references = legalCase.statuteReferences
            let note = aiDraft?.statute ?? legalCase.statute
            let statuteBody: Body = (note == nil && references.isEmpty) ? .unavailable : .statutes(note: note, references)
            let statute = CaseAnalysisStep(letter: "S", title: "Statute", subtitle: "Applicable provisions", symbol: "text.book.closed", body: statuteBody)
            return [issueStep, statute, applicationStep, conclusionStep]
        }
    }
}

/// Splits legal prose into sentences. Uses the system tokenizer, so "s. 300" and "v." stay intact.
enum SentenceSplitter {
    static func sentences(in text: String) -> [String] {
        let tokenizer = NLTokenizer(unit: .sentence)
        tokenizer.string = text
        var result: [String] = []
        tokenizer.enumerateTokens(in: text.startIndex..<text.endIndex) { range, _ in
            let sentence = text[range].trimmingCharacters(in: .whitespacesAndNewlines)
            if !sentence.isEmpty { result.append(sentence) }
            return true
        }
        // The tokenizer breaks after legal abbreviations ("s. 300", "v. State"), so rejoin those.
        var merged: [String] = []
        for sentence in result {
            if let last = merged.last, endsWithAbbreviation(last) || startsMidSentence(sentence) {
                merged[merged.count - 1] = last + " " + sentence
            } else {
                merged.append(sentence)
            }
        }
        return merged.isEmpty ? [text] : merged
    }

    private static let abbreviations: Set<String> = [
        "s.", "ss.", "sec.", "v.", "vs.", "no.", "nos.", "art.", "arts.", "cl.", "r.", "o.",
        "mr.", "mrs.", "ms.", "dr.", "smt.", "shri.", "ltd.", "co.", "i.e.", "e.g.", "viz.", "etc.", "para.", "j.", "cj.",
    ]

    private static func endsWithAbbreviation(_ sentence: String) -> Bool {
        guard let lastWord = sentence.split(separator: " ").last?.lowercased() else { return false }
        return abbreviations.contains(lastWord.trimmingCharacters(in: CharacterSet(charactersIn: "(\"'")))
    }

    private static func startsMidSentence(_ sentence: String) -> Bool {
        guard let first = sentence.first else { return false }
        return first.isLowercase || first.isNumber
    }
}

/// IRAC / ISAC shown as a step rail with one step at a time, instead of four blocks of text.
/// Each step leads with its key sentence; the rest is a short bullet list behind "Show more".
struct CaseAnalysisView: View {
    let legalCase: LegalCase
    var summaryGenerator: any CaseSummaryGenerating = AICaseSummaryGenerator()
    @State private var framework: CaseAnalysisFramework = .irac
    @State private var selectedIndex = 0
    @State private var isExpanded = false
    @State private var aiDraft: GeneratedCaseSummary?
    @State private var isGenerating = false
    @State private var generationError: String?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize

    private var steps: [CaseAnalysisStep] { CaseAnalysisStep.steps(for: legalCase, framework: framework, aiDraft: aiDraft) }
    private var step: CaseAnalysisStep { steps[min(selectedIndex, steps.count - 1)] }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("Case Analysis")
                    .font(.title3.bold())
                Spacer()
                Picker("Framework", selection: $framework) {
                    ForEach(CaseAnalysisFramework.allCases) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)
                .fixedSize()
            }

            aiDraftControls

            stepRail
            stepCard
                .id(step.id)
                .transition(reduceMotion ? .opacity : .asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity),
                                                                  removal: .opacity))
                .gesture(swipeGesture)
        }
        .onChange(of: framework) { _, _ in select(0) }
    }

    // MARK: Step rail

    private var stepRail: some View {
        HStack(spacing: 0) {
            ForEach(Array(steps.enumerated()), id: \.element.id) { index, item in
                if index > 0 {
                    Capsule()
                        .fill(index <= selectedIndex ? CaseWisePalette.accent : Color.primary.opacity(0.12))
                        .frame(height: 2)
                }
                Button { select(index) } label: {
                    VStack(spacing: 8) {
                        Text(item.letter)
                            .font(.headline)
                            .foregroundStyle(index == selectedIndex ? .white : CaseWisePalette.ink)
                            .scaledFrame(width: 44, height: 44, maxScale: 1.4)
                            .background(index == selectedIndex ? CaseWisePalette.primaryFill : CaseWisePalette.card, in: .circle)
                            .overlay(Circle().strokeBorder(Color.primary.opacity(index == selectedIndex ? 0 : 0.12)))
                        // At accessibility sizes four titles can't fit; the card below names the step.
                        if !typeSize.isAccessibilitySize {
                            Text(item.title)
                                .font(.caption.weight(index == selectedIndex ? .semibold : .regular))
                                .foregroundStyle(index == selectedIndex ? CaseWisePalette.ink : .secondary)
                                .lineLimit(1)
                                .fixedSize()
                        }
                    }
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(item.title), step \(index + 1) of \(steps.count)")
                .accessibilityAddTraits(index == selectedIndex ? .isSelected : [])
            }
        }
    }

    // MARK: Step card

    private var stepCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                Image(systemName: step.symbol)
                    .font(.headline)
                    .foregroundStyle(CaseWisePalette.accent)
                    .scaledFrame(width: 36, height: 36)
                    .background(CaseWisePalette.accent.opacity(0.12), in: .rect(cornerRadius: 10, style: .continuous))
                VStack(alignment: .leading, spacing: 2) {
                    Text(step.title).font(.headline)
                    Text(step.subtitle).font(.footnote).foregroundStyle(.secondary)
                }
            }

            stepBody

            HStack {
                if selectedIndex > 0 {
                    Button { select(selectedIndex - 1) } label: {
                        Label(steps[selectedIndex - 1].title, systemImage: "chevron.left")
                    }
                }
                Spacer()
                if selectedIndex < steps.count - 1 {
                    Button { select(selectedIndex + 1) } label: {
                        HStack(spacing: 4) {
                            Text("Next: \(steps[selectedIndex + 1].title)")
                            Image(systemName: "chevron.right")
                        }
                    }
                }
            }
            .font(.subheadline.weight(.semibold))
            .buttonStyle(.borderless)
            .tint(CaseWisePalette.accent)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(CaseWisePalette.card, in: .rect(cornerRadius: 20, style: .continuous))
    }

    @ViewBuilder private var stepBody: some View {
        switch step.body {
        case .points(let points):
            VStack(alignment: .leading, spacing: 12) {
                ForEach(Array(visible(points).enumerated()), id: \.offset) { index, point in
                    numberedPoint(index + 1, point)
                }
                expandToggle(hiddenCount: points.count - visible(points).count)
            }
        case .prose(let text):
            proseBody(text)
        case .statutes(let note, let references):
            VStack(alignment: .leading, spacing: 12) {
                if let note { proseBody(note) }
                statuteGroups(references)
            }
        case .unavailable:
            Label("Not verified in the bundled judgment record.", systemImage: "info.circle")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }

    /// The first sentence as the takeaway, then the rest as bullets.
    private func proseBody(_ text: String) -> some View {
        let sentences = SentenceSplitter.sentences(in: text)
        let rest = Array(sentences.dropFirst())
        return VStack(alignment: .leading, spacing: 12) {
            Text(sentences.first ?? text)
                .font(.title3.weight(.semibold))
                .foregroundStyle(CaseWisePalette.ink)
                .fixedSize(horizontal: false, vertical: true)
                .textSelection(.enabled)
            if !rest.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(Array(visible(rest).enumerated()), id: \.offset) { _, sentence in
                        bullet(sentence)
                    }
                }
                expandToggle(hiddenCount: rest.count - visible(rest).count)
            }
        }
    }

    private func statuteGroups(_ references: [StatuteReference]) -> some View {
        let grouped = Dictionary(grouping: references, by: \.shortAct)
        let acts = references.map(\.shortAct).reduce(into: [String]()) { if !$0.contains($1) { $0.append($1) } }
        return VStack(alignment: .leading, spacing: 12) {
            ForEach(acts, id: \.self) { act in
                VStack(alignment: .leading, spacing: 8) {
                    Text(act).font(.subheadline.weight(.semibold))
                    FlowLayout(spacing: 8) {
                        ForEach(grouped[act]?.compactMap(\.provision) ?? [], id: \.self) { provision in
                            Text(provision)
                                .font(.footnote)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 4)
                                .background(CaseWisePalette.chip, in: .capsule)
                        }
                    }
                }
            }
        }
    }

    // MARK: Pieces

    private func visible<T>(_ items: [T]) -> [T] { isExpanded ? items : Array(items.prefix(2)) }

    @ViewBuilder private func expandToggle(hiddenCount: Int) -> some View {
        if hiddenCount > 0 || isExpanded {
            Button(isExpanded ? "Show less" : "Show \(hiddenCount) more") {
                withAnimation(.snappy) { isExpanded.toggle() }
            }
            .buttonStyle(TextLinkButtonStyle())
        }
    }

    private func bullet(_ text: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Circle().fill(Color.secondary).frame(width: 5, height: 5).alignmentGuide(.firstTextBaseline) { $0.height + 1 }
            Text(text)
                .font(.body)
                .foregroundStyle(CaseWisePalette.ink.opacity(0.85))
                .fixedSize(horizontal: false, vertical: true)
                .textSelection(.enabled)
        }
    }

    private func numberedPoint(_ number: Int, _ text: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text("\(number)")
                .font(.footnote.weight(.bold).monospacedDigit())
                .foregroundStyle(CaseWisePalette.accent)
                .frame(minWidth: 16)
            Text(text)
                .font(.body)
                .fixedSize(horizontal: false, vertical: true)
                .textSelection(.enabled)
        }
    }

    private var swipeGesture: some Gesture {
        DragGesture(minimumDistance: 24).onEnded { value in
            guard abs(value.translation.width) > abs(value.translation.height) * 1.5 else { return }
            if value.translation.width < -40, selectedIndex < steps.count - 1 { select(selectedIndex + 1) }
            if value.translation.width > 40, selectedIndex > 0 { select(selectedIndex - 1) }
        }
    }

    private func select(_ index: Int) {
        withAnimation(reduceMotion ? nil : .snappy(duration: 0.28)) {
            selectedIndex = index
            isExpanded = false
        }
    }

    // MARK: AI draft

    private var aiDraftControls: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 10) {
                Button { Task { await generateDraft() } } label: {
                    if isGenerating {
                        ProgressView().controlSize(.small)
                    } else {
                        Label(aiDraft == nil ? "Generate with AI" : "Regenerate with AI", systemImage: "sparkles")
                    }
                }
                .font(.caption.weight(.semibold))
                .buttonStyle(.bordered)
                .disabled(isGenerating)

                if aiDraft != nil {
                    Text("AI DRAFT")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 8).padding(.vertical, 3)
                        .background(CaseWisePalette.accent, in: .capsule)
                    Button("Use verified summary") { aiDraft = nil }
                        .font(.caption)
                }
            }
            if let generationError {
                Text(generationError).font(.caption2).foregroundStyle(.secondary)
            }
        }
    }

    private func generateDraft() async {
        isGenerating = true
        generationError = nil
        defer { isGenerating = false }
        do {
            aiDraft = try await summaryGenerator.generateSummary(for: legalCase)
        } catch {
            generationError = error.localizedDescription
        }
    }
}

/// Wraps chips onto as many lines as they need.
struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let rows = arrange(subviews, width: proposal.width ?? .infinity)
        let height = rows.map(\.height).reduce(0, +) + spacing * CGFloat(max(rows.count - 1, 0))
        let width = rows.map(\.width).max() ?? 0
        return CGSize(width: proposal.width ?? width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var y = bounds.minY
        for row in arrange(subviews, width: bounds.width) {
            var x = bounds.minX
            for index in row.indices {
                let size = subviews[index].sizeThatFits(.unspecified)
                subviews[index].place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
                x += size.width + spacing
            }
            y += row.height + spacing
        }
    }

    private struct Row { var indices: [Int] = []; var width: CGFloat = 0; var height: CGFloat = 0 }

    private func arrange(_ subviews: Subviews, width: CGFloat) -> [Row] {
        var rows: [Row] = [Row()]
        for index in subviews.indices {
            let size = subviews[index].sizeThatFits(.unspecified)
            let needed = rows[rows.count - 1].indices.isEmpty ? size.width : rows[rows.count - 1].width + spacing + size.width
            if needed > width, !rows[rows.count - 1].indices.isEmpty {
                rows.append(Row())
            }
            let current = rows.count - 1
            rows[current].width += (rows[current].indices.isEmpty ? 0 : spacing) + size.width
            rows[current].height = max(rows[current].height, size.height)
            rows[current].indices.append(index)
        }
        return rows
    }
}
