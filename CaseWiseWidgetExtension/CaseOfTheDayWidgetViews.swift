import SwiftUI
import UIKit
import WidgetKit

/// Beige and terracotta, matching the app's `CaseWisePalette`. Dark mode is near-black.
enum WidgetPalette {
    static let background = dynamic(light: (0.949, 0.929, 0.878), dark: (0.071, 0.071, 0.078))
    static let ink = dynamic(light: (0.102, 0.102, 0.102), dark: (0.949, 0.949, 0.961))
    static let secondary = dynamic(light: (0.361, 0.341, 0.302), dark: (0.671, 0.663, 0.639))
    static let accent = dynamic(light: (0.678, 0.278, 0.125), dark: (0.957, 0.604, 0.447))
    static let chip = dynamic(light: (0.910, 0.878, 0.820), dark: (0.220, 0.212, 0.200))
    static let rule = dynamic(light: (0.102, 0.102, 0.102, 0.14), dark: (1, 1, 1, 0.16))

    private static func dynamic(light: (Double, Double, Double), dark: (Double, Double, Double)) -> Color {
        dynamic(light: (light.0, light.1, light.2, 1), dark: (dark.0, dark.1, dark.2, 1))
    }

    private static func dynamic(light: (Double, Double, Double, Double), dark: (Double, Double, Double, Double)) -> Color {
        Color(uiColor: UIColor { traits in
            let c = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: c.0, green: c.1, blue: c.2, alpha: c.3)
        })
    }
}

struct CaseOfTheDayWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: CaseOfTheDayEntry

    var body: some View {
        content
            .containerBackground(for: .widget) { WidgetPalette.background }
    }

    @ViewBuilder private var content: some View {
        switch entry.content {
        case .selected(let data, let isCurrent):
            caseView(data, isCurrent: isCurrent)
                .widgetURL(CaseWiseDeepLink.caseURL(for: data.caseID))
        case .sample(let data):
            caseView(data, isCurrent: true)
        case .unavailable:
            UnavailableCaseView(isSmall: family == .systemSmall)
        }
    }

    @ViewBuilder private func caseView(_ data: DailyCaseWidgetData, isCurrent: Bool) -> some View {
        Group {
            if family == .systemSmall {
                SmallCaseView(data: data, isCurrent: isCurrent)
            } else {
                MediumCaseView(data: data, isCurrent: isCurrent)
            }
        }
        // A widget can't scroll, so text grows only as far as the fixed frame allows.
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityLabel(data, isCurrent: isCurrent))
        .accessibilityHint("Opens the case study in CaseWise")
        .accessibilityAddTraits(.isLink)
    }

    private func accessibilityLabel(_ data: DailyCaseWidgetData, isCurrent: Bool) -> String {
        let heading = isCurrent ? "Case of the Day" : "Previous Case of the Day"
        var parts = [heading, data.title, "\(data.courtName), \(data.judgmentYear)", "Topic: \(data.legalTopic)"]
        if family != .systemSmall, let summary = data.shortSummary { parts.append(summary) }
        return parts.joined(separator: ". ")
    }
}

// MARK: - Pieces

/// "Case of the Day" with the courthouse mark.
private struct WidgetHeader: View {
    var isCurrent: Bool

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: "building.columns.fill")
                .font(.caption2.weight(.semibold))
            Text(isCurrent ? "Case of the Day" : "Previous Case")
                .font(.caption2.weight(.bold))
                .lineLimit(1)
        }
        .foregroundStyle(WidgetPalette.accent)
        .widgetAccentable()
    }
}

private struct TopicChip: View {
    let topic: String

    var body: some View {
        Text(topic)
            .font(.caption2.weight(.semibold))
            .foregroundStyle(WidgetPalette.ink)
            .lineLimit(1)
            .truncationMode(.tail)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(WidgetPalette.chip, in: Capsule())
    }
}

// MARK: - Small

private struct SmallCaseView: View {
    let data: DailyCaseWidgetData
    let isCurrent: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            WidgetHeader(isCurrent: isCurrent)
            Spacer(minLength: 4)
            Text(data.shortTitle)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(WidgetPalette.ink)
                .lineLimit(4)
                .minimumScaleFactor(0.85)
                .truncationMode(.tail)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 4)
            Text(isCurrent ? data.courtShortName : "Open CaseWise for today's case")
                .font(.caption2.weight(.medium))
                .foregroundStyle(WidgetPalette.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.85)
                .padding(.bottom, 4)
            TopicChip(topic: data.legalTopic)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

// MARK: - Medium

private struct MediumCaseView: View {
    let data: DailyCaseWidgetData
    let isCurrent: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            WidgetHeader(isCurrent: isCurrent)
                .padding(.bottom, 4)
            Text(data.title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(WidgetPalette.ink)
                .lineLimit(2)
                .truncationMode(.tail)
                .fixedSize(horizontal: false, vertical: true)
            courtLine
                .padding(.top, 2)
            if let summary = data.shortSummary {
                Text(summary)
                    .font(.caption)
                    .foregroundStyle(WidgetPalette.secondary)
                    .lineLimit(2)
                    .truncationMode(.tail)
                    .padding(.top, 4)
            }
            Spacer(minLength: 4)
            HStack(alignment: .center, spacing: 8) {
                TopicChip(topic: data.legalTopic)
                    .layoutPriority(-1)
                Spacer(minLength: 4)
                readAffordance
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    /// Full court name when it fits, otherwise the compact form.
    private var courtLine: some View {
        ViewThatFits(in: .horizontal) {
            courtText(data.courtName)
            courtText(data.courtShortName)
        }
    }

    private func courtText(_ court: String) -> some View {
        Text("\(court) · \(String(data.judgmentYear))")
            .font(.caption2.weight(.medium))
            .foregroundStyle(WidgetPalette.secondary)
            .lineLimit(1)
    }

    private var readAffordance: some View {
        HStack(spacing: 4) {
            Text(isCurrent ? "Read case" : "Open CaseWise")
            Image(systemName: "chevron.right")
                .font(.caption2.weight(.bold))
        }
        .font(.caption.weight(.semibold))
        .foregroundStyle(WidgetPalette.accent)
        .fixedSize()
        .widgetAccentable()
    }
}

// MARK: - Unavailable

/// Shown before the app has chosen a case, or when the shared data can't be read.
private struct UnavailableCaseView: View {
    let isSmall: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            WidgetHeader(isCurrent: true)
            Spacer(minLength: 0)
            Image(systemName: "books.vertical")
                .font(.title2)
                .foregroundStyle(WidgetPalette.secondary)
            Text("Open CaseWise to get today's case.")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(WidgetPalette.ink)
                .lineLimit(3)
            if !isSmall {
                Text("A verified judgment from your library appears here each day.")
                    .font(.caption)
                    .foregroundStyle(WidgetPalette.secondary)
                    .lineLimit(2)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .accessibilityElement(children: .combine)
    }
}
