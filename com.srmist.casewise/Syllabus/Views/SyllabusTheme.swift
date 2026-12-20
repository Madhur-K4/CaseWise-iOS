import SwiftUI
import UIKit

/// Colours shared with the rest of CaseWise so onboarding matches existing screens.
enum SyllabusTheme {
    static let background = CaseWisePalette.background
    static let card = CaseWisePalette.card
    static let mutedCard = CaseWisePalette.chip
    static let iconTile = CaseWisePalette.chip
    static let ink = CaseWisePalette.ink
    static let heading = Color(light: Color(red: 0.10, green: 0.20, blue: 0.35), dark: Color(red: 0.75, green: 0.84, blue: 0.97))
    static let accent = CaseWisePalette.accent
    static let success = Color(red: 0.15, green: 0.65, blue: 0.45)
    static let successText = CaseWisePalette.successText
    static let secondaryText = Color.gray.opacity(0.85)
}

/// The black capsule button used for primary actions across CaseWise.
struct SyllabusPrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 52)
            .background(CaseWisePalette.primaryFill, in: .capsule)
            .opacity(isEnabled ? (configuration.isPressed ? 0.8 : 1) : 0.35)
    }
}

/// Custom header matching the existing CaseWise screens, which hide the system bar.
struct SyllabusHeader: View {
    let title: String
    var showsBackButton = true
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        HStack {
            if showsBackButton {
                Button { dismiss() } label: {
                    Image(systemName: "chevron.left")
                        .font(.title3.weight(.medium))
                        .foregroundStyle(SyllabusTheme.accent)
                        .frame(width: 38, height: 38)
                        .background(Color.primary.opacity(0.05), in: .circle)
                }
                .accessibilityLabel("Back")
            } else {
                Color.clear.frame(width: 38, height: 38)
            }
            Spacer()
            Text(title)
                .font(.headline.weight(.bold))
                .foregroundStyle(SyllabusTheme.ink)
            Spacer()
            Color.clear.frame(width: 38, height: 38)
        }
        .padding(.horizontal, 20)
        .padding(.top, 10)
        .padding(.bottom, 12)
    }
}

/// The CaseWise palette. Every token has a light and a dark value, so screens follow the
/// system appearance.
enum CaseWisePalette {
    static let background = Color(light: Color(red: 0.95, green: 0.93, blue: 0.88), dark: Color(red: 0.07, green: 0.07, blue: 0.08))
    static let card = Color(light: .white, dark: Color(red: 0.14, green: 0.14, blue: 0.15))
    static let chip = Color(light: Color(red: 0.91, green: 0.88, blue: 0.82), dark: Color(red: 0.22, green: 0.21, blue: 0.20))
    static let ink = Color(light: Color(red: 0.1, green: 0.1, blue: 0.1), dark: Color(red: 0.95, green: 0.95, blue: 0.96))
    static let accent = Color(light: Color(red: 0.15, green: 0.55, blue: 0.98), dark: Color(red: 0.35, green: 0.66, blue: 1.0))
    static let muted = Color.secondary
    /// Fill for primary buttons and selected chips; their labels stay white in both modes.
    static let primaryFill = Color(light: .black, dark: Color(red: 0.30, green: 0.30, blue: 0.32))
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
