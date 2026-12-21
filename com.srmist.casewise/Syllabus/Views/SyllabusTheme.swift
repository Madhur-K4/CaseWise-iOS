import SwiftUI
import UIKit

/// Colours shared with the rest of CaseWise so onboarding matches existing screens.
enum SyllabusTheme {
    static let background = CaseWisePalette.background
    static let card = CaseWisePalette.card
    static let mutedCard = CaseWisePalette.chip
    static let iconTile = CaseWisePalette.chip
    static let ink = CaseWisePalette.ink
    static let heading = CaseWisePalette.ink
    static let accent = CaseWisePalette.accent
    static let success = Color(red: 0.15, green: 0.65, blue: 0.45)
    static let successText = CaseWisePalette.successText
    static let secondaryText = Color.secondary
}

/// The slate capsule button used for primary actions across CaseWise.
struct SyllabusPrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(minHeight: 50)
            .background(CaseWisePalette.primaryFill, in: .capsule)
            .opacity(isEnabled ? (configuration.isPressed ? 0.8 : 1) : 0.35)
    }
}

/// Accent-coloured text link such as See All or Read More. The touch target reaches the 44 pt
/// minimum from the Human Interface Guidelines without changing the layout around it.
struct TextLinkButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.medium))
            .foregroundStyle(CaseWisePalette.accent)
            .padding(.vertical, 12)
            .contentShape(.rect)
            .padding(.vertical, -12)
            .opacity(configuration.isPressed ? 0.5 : 1)
    }
}

extension View {
    /// A fixed frame that grows with the reader's text size, so symbols never outgrow their tile.
    func scaledFrame(width: CGFloat, height: CGFloat, maxScale: CGFloat = 2, alignment: Alignment = .center) -> some View {
        modifier(ScaledFrame(width: width, height: height, maxScale: maxScale, alignment: alignment))
    }
}

extension View {
    /// Like `scaledFrame`, for the width only.
    func scaledWidth(_ width: CGFloat, maxScale: CGFloat = 2) -> some View {
        modifier(ScaledFrame(width: width, height: nil, maxScale: maxScale, alignment: .leading))
    }
}

private struct ScaledFrame: ViewModifier {
    @ScaledMetric(relativeTo: .body) private var scale: CGFloat = 1
    let width: CGFloat
    let height: CGFloat?
    let maxScale: CGFloat
    let alignment: Alignment

    func body(content: Content) -> some View {
        // Never shrinks below the design size, which keeps touch targets at 44 pt.
        let factor = min(max(scale, 1), maxScale)
        content.frame(width: width * factor, height: height.map { $0 * factor }, alignment: alignment)
    }
}

/// A row that stacks vertically at accessibility text sizes instead of truncating.
struct AdaptiveRow<Content: View>: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    var spacing: CGFloat = 12
    @ViewBuilder var content: Content

    var body: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: spacing))
            : AnyLayout(HStackLayout(spacing: spacing))
        layout { content }
    }
}

extension DynamicTypeSize {
    /// Two flexible columns, or one at accessibility text sizes.
    var cardColumns: [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: 12), count: isAccessibilitySize ? 1 : 2)
    }
}

/// The CaseWise palette. Every token has a light and a dark value, so screens follow the
/// system appearance.
enum CaseWisePalette {
    static let background = Color(light: Color(red: 0.95, green: 0.93, blue: 0.88), dark: Color(red: 0.07, green: 0.07, blue: 0.08))
    static let card = Color(light: .white, dark: Color(red: 0.14, green: 0.14, blue: 0.15))
    static let chip = Color(light: Color(red: 0.91, green: 0.88, blue: 0.82), dark: Color(red: 0.22, green: 0.21, blue: 0.20))
    static let ink = Color(light: Color(red: 0.1, green: 0.1, blue: 0.1), dark: Color(red: 0.95, green: 0.95, blue: 0.96))
    /// Terracotta: links, icons and selected tabs.
    static let accent = Color(light: Color(red: 0.678, green: 0.278, blue: 0.125), dark: Color(red: 0.957, green: 0.604, blue: 0.447))
    static let muted = Color.secondary
    /// Slate fill for primary buttons and selected chips; their labels stay white in both modes.
    static let primaryFill = Color(light: Color(red: 0.173, green: 0.271, blue: 0.306), dark: Color(red: 0.271, green: 0.392, blue: 0.435))
    /// Translucent card that lets the beige background show through in light mode.
    static let softCard = Color(light: .white.opacity(0.8), dark: Color(red: 0.14, green: 0.14, blue: 0.15))
    static let border = Color(light: Color(red: 0.88, green: 0.84, blue: 0.77), dark: Color(red: 0.26, green: 0.26, blue: 0.28))
    static let bodyText = Color(light: Color(red: 0.2, green: 0.25, blue: 0.32), dark: Color(red: 0.82, green: 0.85, blue: 0.90))
    static let metaText = Color(light: Color(red: 0.35, green: 0.42, blue: 0.55), dark: Color(red: 0.66, green: 0.72, blue: 0.82))
    static let successText = Color(light: Color(red: 0.15, green: 0.55, blue: 0.35), dark: Color(red: 0.42, green: 0.80, blue: 0.60))
    static let badgeText = Color(light: Color(red: 0.20, green: 0.29, blue: 0.32), dark: Color(red: 0.80, green: 0.88, blue: 0.91))
    static let badgeFill = Color(light: Color(red: 0.87, green: 0.91, blue: 0.92), dark: Color(red: 0.19, green: 0.25, blue: 0.28))
    static let warmChipText = Color(light: Color(red: 0.38, green: 0.24, blue: 0.2), dark: Color(red: 0.95, green: 0.82, blue: 0.76))
    static let warmChipFill = Color(light: Color(red: 0.96, green: 0.88, blue: 0.84), dark: Color(red: 0.30, green: 0.21, blue: 0.18))
    static let greenChipText = Color(light: Color(red: 0.17, green: 0.39, blue: 0.32), dark: Color(red: 0.70, green: 0.89, blue: 0.80))
    static let greenChipFill = Color(light: Color(red: 0.88, green: 0.94, blue: 0.90), dark: Color(red: 0.14, green: 0.26, blue: 0.21))
    /// Icon tiles on Home's quick actions; their symbols are white in both modes.
    static let tileTerracotta = Color(red: 0.678, green: 0.278, blue: 0.125)
    static let tileOchre = Color(red: 0.753, green: 0.541, blue: 0.169)
    static let tileSlate = Color(red: 0.243, green: 0.455, blue: 0.522)
    static let tileSage = Color(red: 0.357, green: 0.478, blue: 0.420)
}

extension Color {
    /// A colour that resolves to `light` or `dark` with the current appearance.
    ///
    /// SwiftUI may resolve colours on its background render thread, so the provider must not be
    /// main-actor isolated (the target's default); an isolated closure traps at runtime.
    nonisolated init(light: Color, dark: Color) {
        let lightColor = UIColor(light)
        let darkColor = UIColor(dark)
        self.init(uiColor: UIColor { @Sendable traits in
            traits.userInterfaceStyle == .dark ? darkColor : lightColor
        })
    }
}
