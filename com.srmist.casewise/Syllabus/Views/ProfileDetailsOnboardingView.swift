import Foundation
import SwiftUI

/// Checks the name and email a new student enters during sign-up.
nonisolated enum ProfileDetailsValidator {
    static func normalizedName(_ name: String) -> String {
        name.split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }

    static func normalizedEmail(_ email: String) -> String {
        email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

    /// An error to show for `name`, or `nil` when it is acceptable.
    static func nameError(_ name: String) -> String? {
        let name = normalizedName(name)
        if name.isEmpty { return "Enter your name." }
        if name.count < 2 { return "Enter your full name." }
        if name.count > 80 { return "Use 80 characters or fewer." }
        return nil
    }

    /// An error to show for `email`, or `nil` when it is a plausible address.
    static func emailError(_ email: String) -> String? {
        let email = normalizedEmail(email)
        if email.isEmpty { return "Enter your email address." }
        let pattern = #"^[a-z0-9._%+\-]+@[a-z0-9\-]+(\.[a-z0-9\-]+)*\.[a-z]{2,}$"#
        guard email.count <= 254, email.range(of: pattern, options: .regularExpression) != nil,
              !email.contains("..") else {
            return "Enter a valid email address, like name@example.com."
        }
        return nil
    }
}

/// Sign-up step 1 of 2: the student's name and email, saved to the on-device profile that Home
/// and Profile show. Step 2 is the syllabus upload.
struct ProfileDetailsOnboardingView: View {
    private enum Field: Hashable { case name, email }

    @AppStorage(AppSession.profileNameKey) private var storedName = ""
    @AppStorage(AppSession.profileEmailKey) private var storedEmail = ""
    @State private var name = ""
    @State private var email = ""
    @State private var showsErrors = false
    @State private var goToSyllabus = false
    @State private var didLoad = false
    @FocusState private var focus: Field?

    private var nameError: String? { ProfileDetailsValidator.nameError(name) }
    private var emailError: String? { ProfileDetailsValidator.emailError(email) }

    var body: some View {
        ZStack {
            SyllabusTheme.background.ignoresSafeArea()

            VStack(spacing: 0) {
                SyllabusHeader(title: "Your details", showsBackButton: true)

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 22) {
                        introduction
                        VStack(spacing: 16) {
                            field("Full name", text: $name, error: nameError, kind: .name)
                            field("Email", text: $email, error: emailError, kind: .email)
                        }
                        privacyNote
                    }
                    .padding(.horizontal, 24)
                    .padding(.bottom, 24)
                }
                .scrollBounceBehavior(.basedOnSize)
                .scrollDismissesKeyboard(.interactively)

                Button("Continue", action: submit)
                    .buttonStyle(SyllabusPrimaryButtonStyle())
                    .padding(.horizontal, 24)
                    .padding(.top, 8)
                    .padding(.bottom, 16)
                    .accessibilityHint("Saves your details and continues to the syllabus upload")
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .onAppear {
            // Pre-fill details from an earlier, unfinished sign-up.
            guard !didLoad else { return }
            didLoad = true
            name = storedName
            email = storedEmail
        }
        .navigationDestination(isPresented: $goToSyllabus) {
            SyllabusOnboardingView()
        }
    }

    private var introduction: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("STEP 1 OF 2")
                .font(.caption.weight(.bold))
                .tracking(1)
                .foregroundStyle(SyllabusTheme.secondaryText)
            Image(systemName: "person.text.rectangle.fill")
                .font(.title)
                .foregroundStyle(.white)
                .frame(width: 52, height: 52)
                .background(CaseWisePalette.primaryFill, in: .rect(cornerRadius: 14))
                .accessibilityHidden(true)
                .padding(.top, 2)
            Text("Tell us about you")
                .font(.title.weight(.bold))
                .foregroundStyle(SyllabusTheme.ink)
                .padding(.top, 6)
            Text("Your name personalises Home and your profile. Next, you'll upload your syllabus.")
                .font(.subheadline)
                .foregroundStyle(SyllabusTheme.secondaryText)
                .lineSpacing(3)
        }
        .padding(.top, 4)
    }

    private func field(_ title: String, text: Binding<String>, error: String?, kind: Field) -> some View {
        let visibleError = showsErrors ? error : nil
        return VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(SyllabusTheme.ink)
            TextField(title, text: text, prompt: Text(kind == .name ? "e.g. Priya Sharma" : "name@example.com"))
                .font(.callout)
                .textContentType(kind == .name ? .name : .emailAddress)
                .keyboardType(kind == .name ? .default : .emailAddress)
                .textInputAutocapitalization(kind == .name ? .words : .never)
                .autocorrectionDisabled()
                .submitLabel(kind == .name ? .next : .continue)
                .focused($focus, equals: kind)
                .onSubmit { kind == .name ? (focus = .email) : submit() }
                .padding(.horizontal, 14)
                .frame(height: 50)
                .background(SyllabusTheme.card, in: .rect(cornerRadius: 14))
                .overlay {
                    RoundedRectangle(cornerRadius: 14)
                        .strokeBorder(visibleError == nil ? Color.primary.opacity(0.06) : Color.red.opacity(0.7), lineWidth: 1)
                }
                .accessibilityLabel(title)
                .accessibilityIdentifier(kind == .name ? "profileNameField" : "profileEmailField")
            if let visibleError {
                Label(visibleError, systemImage: "exclamationmark.circle.fill")
                    .font(.footnote)
                    .foregroundStyle(.red)
            }
        }
    }

    private var privacyNote: some View {
        Label("Saved only on this device. You can change these later in Profile.", systemImage: "lock.fill")
            .font(.footnote)
            .foregroundStyle(SyllabusTheme.secondaryText)
    }

    private func submit() {
        guard nameError == nil, emailError == nil else {
            showsErrors = true
            focus = nameError != nil ? .name : .email
            return
        }
        name = ProfileDetailsValidator.normalizedName(name)
        email = ProfileDetailsValidator.normalizedEmail(email)
        storedName = name
        storedEmail = email
        focus = nil
        goToSyllabus = true
    }
}

#Preview {
    NavigationStack { ProfileDetailsOnboardingView() }
        .environment(SyllabusStore())
}
