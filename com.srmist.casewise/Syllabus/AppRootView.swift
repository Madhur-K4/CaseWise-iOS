import SwiftUI

/// Keys for the on-device session and profile. CaseWise has no account server, so signing
/// out only returns to the welcome screen; progress and the syllabus stay on this device.
enum AppSession {
    static let signedOutKey = "casewise.session.signedOut"
    static let profileNameKey = "casewise.profile.name"
    static let profileEmailKey = "casewise.profile.email"
    /// A small JPEG of the profile picture, chosen in Profile.
    static let profilePhotoKey = "casewise.profile.photo"
}

/// Routes first-time and signed-out users to the welcome screen, and everyone else to the
/// tabbed app.
struct AppRootView: View {
    @Environment(SyllabusStore.self) private var syllabusStore
    @Environment(DailyCaseController.self) private var dailyCase
    @Environment(CaseDeepLinkRouter.self) private var deepLinkRouter
    @EnvironmentObject private var progressStore: ProgressStore
    @AppStorage(AppSession.signedOutKey) private var isSignedOut = false

    private var showsWelcome: Bool { syllabusStore.needsOnboarding || isSignedOut }

    var body: some View {
        Group {
            if showsWelcome {
                NavigationStack { ContentView() }
                    .transition(.opacity)
            } else {
                MainTabView()
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.3), value: showsWelcome)
        .tint(CaseWisePalette.accent)
        // Widget taps arrive as casewise://case/<caseID>.
        .onOpenURL { url in
            deepLinkRouter.handle(url, knownCases: [dailyCase.todayCase].compactMap { $0 })
        }
        // The tab bar pushes linked cases onto Home; the welcome screen has no tabs, so cover it.
        .fullScreenCover(item: welcomeLinkedCase) { legalCase in
            NavigationStack {
                CaseStudyView(legalCase: legalCase)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("Close", systemImage: "xmark") { deepLinkRouter.presentedCase = nil }
                        }
                    }
            }
                .environmentObject(progressStore)
        }
        .alert("Case Unavailable", isPresented: linkFailureShown) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(deepLinkRouter.failureMessage ?? "")
        }
    }

    private var welcomeLinkedCase: Binding<LegalCase?> {
        Binding(get: { showsWelcome ? deepLinkRouter.presentedCase : nil },
                set: { deepLinkRouter.presentedCase = $0 })
    }

    private var linkFailureShown: Binding<Bool> {
        Binding(get: { deepLinkRouter.failureMessage != nil },
                set: { if !$0 { deepLinkRouter.failureMessage = nil } })
    }
}

enum AppTab: Hashable {
    case home, cases, study, profile
}

/// The system tab bar (Liquid Glass on iOS 26). Each tab keeps its own navigation stack.
struct MainTabView: View {
    @State private var selection: AppTab = .home
    @Environment(CaseDeepLinkRouter.self) private var deepLinkRouter

    var body: some View {
        @Bindable var deepLinkRouter = deepLinkRouter
        TabView(selection: $selection) {
            Tab("Home", systemImage: "house.fill", value: AppTab.home) {
                NavigationStack {
                    DashboardView(selectedTab: $selection)
                        // A widget tap opens that case study on Home.
                        .navigationDestination(item: $deepLinkRouter.presentedCase) { legalCase in
                            CaseStudyView(legalCase: legalCase)
                        }
                }
            }
            Tab("Cases", systemImage: "books.vertical.fill", value: AppTab.cases) {
                NavigationStack { LatestCasesView() }
            }
            Tab("Study", systemImage: "graduationcap.fill", value: AppTab.study) {
                NavigationStack { StudyView() }
            }
            Tab("Profile", systemImage: "person.crop.circle.fill", value: AppTab.profile) {
                NavigationStack { ProfileView() }
            }
        }
        .tabBarMinimizeBehavior(.onScrollDown)
        // Screens whose content fits don't bounce as if there were more to scroll.
        .scrollBounceBehavior(.basedOnSize)
        .tint(CaseWisePalette.accent)
        .onChange(of: deepLinkRouter.presentedCase?.id, initial: true) { _, caseID in
            if caseID != nil { selection = .home }
        }
    }
}
