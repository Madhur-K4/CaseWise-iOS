import SwiftUI

@main
struct com_srmist_casewiseApp: App {
    @StateObject private var progressStore = ProgressStore()
    @State private var syllabusStore = SyllabusStore()
    @State private var vaultStore = VaultStore()
    @State private var generatedQuizStore = GeneratedQuizStore()
    @State private var dailyCase = DailyCaseController()
    @State private var deepLinkRouter = CaseDeepLinkRouter()
    @Environment(\.scenePhase) private var scenePhase

    init() {
        #if DEBUG
        // UI tests launch with -uiTestReset to start from a clean install.
        if ProcessInfo.processInfo.arguments.contains("-uiTestReset") {
            UITestSupport.resetAllData()
            _progressStore = StateObject(wrappedValue: ProgressStore())
            _syllabusStore = State(initialValue: SyllabusStore())
            _vaultStore = State(initialValue: VaultStore())
            _generatedQuizStore = State(initialValue: GeneratedQuizStore())
        }
        #endif
    }

    var body: some Scene {
        WindowGroup {
            AppRootView()
                .environmentObject(progressStore)
                .environment(syllabusStore)
                .environment(vaultStore)
                .environment(generatedQuizStore)
                .environment(dailyCase)
                .environment(deepLinkRouter)
                .task {
                    await refreshDailyCase(forceNewSelection: Self.launchRequestsNewDailyCase)
                    // Midnight while the app is open: pick the next day's case.
                    for await _ in NotificationCenter.default.notifications(named: .NSCalendarDayChanged) {
                        await refreshDailyCase()
                    }
                }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { Task { await refreshDailyCase() } }
        }
    }

    /// Keeps today's Case of the Day selected and the widget's shared copy up to date.
    private func refreshDailyCase(forceNewSelection: Bool = false) async {
        await dailyCase.refresh(syllabusCaseIDs: syllabusStore.mappedCaseIDs, forceNewSelection: forceNewSelection)
    }

    /// Debug builds launched with `-casewiseRotateDailyCase` move on to the next daily case, to
    /// exercise the widget reload without waiting for midnight.
    private static var launchRequestsNewDailyCase: Bool {
        #if DEBUG
        ProcessInfo.processInfo.arguments.contains("-casewiseRotateDailyCase")
        #else
        false
        #endif
    }
}

#if DEBUG
/// Test-only helper. Not compiled into Release builds.
enum UITestSupport {
    static func resetAllData() {
        if let bundleID = Bundle.main.bundleIdentifier {
            UserDefaults.standard.removePersistentDomain(forName: bundleID)
        }
        for directory in [SyllabusFileStorage.defaultDirectory, VaultStore.defaultDirectory, GeneratedQuizFileStorage.defaultDirectory] {
            try? FileManager.default.removeItem(at: directory)
        }
        DailyCaseWidgetStore().clear()
        CaseWiseAppGroup.sharedDefaults?.removeObject(forKey: DailyCaseService.stateKey)
    }
}
#endif
