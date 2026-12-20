import SwiftUI

struct ContentView: View {
    @State private var showProviderNotice = false
    @State private var noticeMessage = ""
    @State private var navigateToDashboard = false
    @Environment(SyllabusStore.self) private var syllabusStore
    @AppStorage(AppSession.signedOutKey) private var isSignedOut = false

    var body: some View {
        ZStack {
            CaseWisePalette.background.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
              VStack(spacing: 0) {
                Spacer(minLength: 35)

                VStack(spacing: 10) {
                    BuildingIconShape()
                        .stroke(Color.gray.opacity(0.4), lineWidth: 1.5)
                        .frame(width: 30, height: 26)
                    Text("CASEWISE")
                        .font(.system(.title, design: .serif, weight: .bold))
                        .foregroundStyle(CaseWisePalette.ink)
                        .tracking(2)
                    Text("Learn law through real cases")
                        .font(.subheadline)
                        .foregroundStyle(Color(red: 0.45, green: 0.52, blue: 0.55))
                }

                Spacer(minLength: 20)

                BuildingIconShape()
                    .stroke(CaseWisePalette.ink,
                            style: StrokeStyle(lineWidth: 5.5, lineCap: .round, lineJoin: .round))
                    .frame(width: 245, height: 275)
                    .padding(.vertical, 8)

                Spacer(minLength: 20)

                VStack(spacing: 14) {
                    Button {
                        noticeMessage = "Apple sign-in is not configured in this offline MVP. Continue offline to use local learning content."
                        showProviderNotice = true
                    } label: {
                        Label("Continue with Apple", systemImage: "apple.logo")
                            .font(.headline)
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity).frame(height: 52)
                            .background(CaseWisePalette.primaryFill, in: RoundedRectangle(cornerRadius: 20))
                    }

                    Button {
                        noticeMessage = "Google sign-in is not configured in this offline MVP. Continue offline to use local learning content."
                        showProviderNotice = true
                    } label: {
                        HStack(spacing: 9) {
                            Text("G")
                                .font(.title3.weight(.bold))
                                .foregroundStyle(AngularGradient(colors: [.blue, .green, .yellow, .red, .blue], center: .center))
                            Text("Continue with Google")
                                .font(.headline)
                                .foregroundStyle(CaseWisePalette.ink)
                        }
                        .frame(maxWidth: .infinity).frame(height: 52)
                        .background(CaseWisePalette.card, in: RoundedRectangle(cornerRadius: 20))
                        .overlay(RoundedRectangle(cornerRadius: 20).stroke(Color.primary.opacity(0.06), lineWidth: 1))
                    }

                    VStack(spacing: 4) {
                        Text("By continuing, you agree to our")
                        HStack(spacing: 4) {
                            Button("Terms of Use") {
                                noticeMessage = "Terms of Use are not bundled in this offline MVP."
                                showProviderNotice = true
                            }.underline()
                            Text("and")
                            Button("Privacy Policy.") {
                                noticeMessage = "Privacy information is not bundled in this offline MVP. Progress is stored locally on this device."
                                showProviderNotice = true
                            }.underline()
                        }
                    }
                    .font(.caption)
                    .foregroundStyle(Color(red: 0.55, green: 0.66, blue: 0.73))
                    .multilineTextAlignment(.center)
                    .padding(.top, 6)

                    Button("Continue offline") {
                        // Returning users who signed out go straight back in; first-time users sign up.
                        if syllabusStore.needsOnboarding { navigateToDashboard = true } else { isSignedOut = false }
                    }
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Color(light: Color(red: 0.15, green: 0.35, blue: 0.55), dark: Color(red: 0.60, green: 0.78, blue: 0.95)))
                        .padding(.top, 2)
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 20)

                Spacer(minLength: 18)
              }
              .frame(maxWidth: .infinity)
              .padding(.vertical, 12)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .navigationBarBackButtonHidden(true)
        .navigationDestination(isPresented: $navigateToDashboard) {
            // First-time users give their name and email, then upload their syllabus.
            ProfileDetailsOnboardingView()
        }
        .alert("CaseWise", isPresented: $showProviderNotice) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(noticeMessage)
        }
    }
}

nonisolated struct BuildingIconShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let roofHeight = rect.height * 0.36
        path.move(to: CGPoint(x: rect.width * 0.08, y: roofHeight))
        path.addLine(to: CGPoint(x: rect.width * 0.5, y: 0))
        path.addLine(to: CGPoint(x: rect.width * 0.92, y: roofHeight))
        path.closeSubpath()
        let pillarTop = rect.height * 0.48
        let pillarBottom = rect.height * 0.88
        for ratio in [0.18, 0.39, 0.61, 0.82] {
            path.move(to: CGPoint(x: rect.width * ratio, y: pillarTop))
            path.addLine(to: CGPoint(x: rect.width * ratio, y: pillarBottom))
        }
        path.move(to: CGPoint(x: rect.width * 0.05, y: rect.height))
        path.addLine(to: CGPoint(x: rect.width * 0.95, y: rect.height))
        return path
    }
}

#Preview {
    NavigationStack { ContentView().environmentObject(ProgressStore()) }
        .environment(SyllabusStore())
}
