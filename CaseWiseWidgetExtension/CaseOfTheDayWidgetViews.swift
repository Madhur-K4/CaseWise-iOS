import SwiftUI
import UIKit
import WidgetKit

/// Navy, grey and white, matching CaseWise's restrained legal look. Dark mode inverts to navy.
enum WidgetPalette {
    static let background = dynamic(light: (1, 1, 1), dark: (0.067, 0.102, 0.169))
    static let ink = dynamic(light: (0.106, 0.165, 0.290), dark: (0.96, 0.97, 0.98))
    static let secondary = dynamic(light: (0.388, 0.420, 0.475), dark: (0.690, 0.725, 0.780))
    static let accent = dynamic(light: (0.106, 0.165, 0.290), dark: (0.620, 0.710, 0.855))
    static let chip = dynamic(light: (0.933, 0.945, 0.961), dark: (0.141, 0.188, 0.282))
    static let rule = dynamic(light: (0.106, 0.165, 0.290, 0.14), dark: (1, 1, 1, 0.16))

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

/// "CASE OF THE DAY" with the courthouse mark.
private struct WidgetHeader: View {
    var isCurrent: Bool

    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: "building.columns.fill")
                .font(.system(size: 10, weight: .semibold))
            Text(isCurrent ? "CASE OF THE DAY" : "PREVIOUS CASE")
                .font(.system(size: 10, weight: .bold))
                .tracking(0.9)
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
            .font(.system(size: 10.5, weight: .semibold))
            .foregroundStyle(WidgetPalette.ink)
            .lineLimit(1)
            .truncationMode(.tail)
            .padding(.horizontal, 7)
            .padding(.vertical, 3)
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
            Spacer(minLength: 6)
            Text(data.shortTitle)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(WidgetPalette.ink)
                .lineLimit(4)
                .minimumScaleFactor(0.85)
                .truncationMode(.tail)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 6)
            Text(isCurrent ? data.courtShortName : "Open CaseWise for today's case")
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(WidgetPalette.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.85)
                .padding(.bottom, 5)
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
                .padding(.bottom, 6)
            Text(data.title)
                .font(.system(size: 14.5, weight: .semibold))
                .foregroundStyle(WidgetPalette.ink)
                .lineLimit(2)
                .truncationMode(.tail)
                .fixedSize(horizontal: false, vertical: true)
            courtLine
                .padding(.top, 2)
            if let summary = data.shortSummary {
                Text(summary)
                    .font(.system(size: 11.5))
                    .foregroundStyle(WidgetPalette.secondary)
                    .lineLimit(2)
                    .truncationMode(.tail)
                    .padding(.top, 5)
            }
            Spacer(minLength: 6)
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
            .font(.system(size: 11, weight: .medium))
            .foregroundStyle(WidgetPalette.secondary)
            .lineLimit(1)
    }

    private var readAffordance: some View {
        HStack(spacing: 3) {
            Text(isCurrent ? "Read case" : "Open CaseWise")
            Image(systemName: "chevron.right")
                .font(.system(size: 9, weight: .bold))
        }
        .font(.system(size: 11.5, weight: .semibold))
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
        VStack(alignment: .leading, spacing: 6) {
            WidgetHeader(isCurrent: true)
            Spacer(minLength: 0)
            Image(systemName: "books.vertical")
                .font(.system(size: isSmall ? 22 : 24, weight: .regular))
                .foregroundStyle(WidgetPalette.secondary)
            Text("Open CaseWise to get today's case.")
                .font(.system(size: isSmall ? 13 : 14, weight: .semibold))
                .foregroundStyle(WidgetPalette.ink)
                .lineLimit(3)
            if !isSmall {
                Text("A verified judgment from your library appears here each day.")
                    .font(.system(size: 11.5))
                    .foregroundStyle(WidgetPalette.secondary)
                    .lineLimit(2)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .accessibilityElement(children: .combine)
    }
}
