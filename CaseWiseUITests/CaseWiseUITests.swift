import XCTest

/// End-to-end checks that drive the app like a tester would. Each test starts from a clean
/// install (`-uiTestReset`, Debug builds only).
final class CaseWiseUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = false
    }

    // MARK: Helpers

    private func launch(onboarded: Bool = true, extra: [String] = []) {
        app = XCUIApplication()
        app.launchArguments = ["-uiTestReset"] + extra
        if onboarded { app.launchArguments += ["-casewise.syllabus.onboardingCompleted", "YES"] }
        app.launch()
    }

    private func tab(_ name: String) {
        let button = app.tabBars.buttons[name]
        XCTAssertTrue(button.waitForExistence(timeout: 5), "Tab \(name) missing")
        button.tap()
    }

    private func text(_ value: String, timeout: TimeInterval = 5) -> XCUIElement {
        app.staticTexts[value]
    }

    private func textContaining(_ value: String) -> XCUIElement {
        app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", value)).firstMatch
    }

    private func button(containing value: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label CONTAINS %@", value)).firstMatch
    }

    private func assertExists(_ element: XCUIElement, _ message: String, timeout: TimeInterval = 5,
                              file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(element.waitForExistence(timeout: timeout), message, file: file, line: line)
    }

    /// Taps a filter chip, scrolling the horizontal chip row if it is off screen.
    private func tapChip(_ name: String) {
        let chip = app.buttons[name]
        XCTAssertTrue(chip.waitForExistence(timeout: 5), "Chip \(name) missing")
        var swipes = 0
        while chip.frame.maxX > app.frame.maxX - 8 && swipes < 4 {
            app.buttons["Supreme Court"].firstMatch.swipeLeft()
            swipes += 1
        }
        while chip.frame.minX < 8 && swipes < 8 {
            app.buttons["Supreme Court"].firstMatch.swipeRight()
            swipes += 1
        }
        chip.tap()
    }

    private func scrollTo(_ element: XCUIElement, maxSwipes: Int = 12) {
        var swipes = 0
        while !element.isHittable && swipes < maxSwipes {
            app.swipeUp()
            swipes += 1
        }
    }

    /// Answers every question in an open quiz (first option each time) and finishes it.
    /// Fails if the quiz closes before the results screen, which was the subject-wise bug.
    private func completeOpenQuiz(expectedQuestions: Int? = nil, file: StaticString = #filePath, line: UInt = #line) {
        var answered = 0
        while answered < 30 {
            let option = app.buttons["quizOption"].firstMatch
            XCTAssertTrue(option.waitForExistence(timeout: 5),
                          "Quiz closed or lost its options after \(answered) answer(s)", file: file, line: line)
            // Answers are not revealed while answering.
            XCTAssertFalse(app.staticTexts["Correct answer".uppercased()].exists, "Answer revealed mid-quiz", file: file, line: line)
            option.tap()
            answered += 1
            if app.buttons["Finish Quiz"].exists {
                app.buttons["Finish Quiz"].tap()
                break
            }
            let next = app.buttons["Next"]
            XCTAssertTrue(next.waitForExistence(timeout: 3), "No Next button", file: file, line: line)
            XCTAssertTrue(next.isEnabled, "Next disabled after choosing an answer", file: file, line: line)
            next.tap()
        }
        if let expectedQuestions {
            XCTAssertEqual(answered, expectedQuestions, "Unexpected number of questions", file: file, line: line)
        }
        XCTAssertTrue(app.staticTexts["Quiz Complete"].waitForExistence(timeout: 5), "Results screen missing", file: file, line: line)
        XCTAssertTrue(app.staticTexts["Review your answers"].exists, "Answer review missing", file: file, line: line)
    }

    // MARK: Launch and onboarding

    func testFirstLaunchShowsWelcomeThenSyllabusUpload() {
        launch(onboarded: false)
        assertExists(text("CASEWISE"), "Welcome screen not shown on first launch")
        app.buttons["Continue offline"].tap()
        assertExists(text("Tell us about you"), "Name and email step not shown after Continue offline")

        // Invalid details are rejected.
        app.buttons["Continue"].tap()
        assertExists(text("Enter your name."), "Empty name accepted")
        let name = app.textFields["profileNameField"]
        name.tap()
        name.typeText("Priya Sharma")
        let email = app.textFields["profileEmailField"]
        email.tap()
        email.typeText("priya@")
        app.buttons["Continue"].tap()
        assertExists(text("Enter a valid email address, like name@example.com."), "Invalid email accepted")

        email.typeText("example.com")
        app.buttons["Continue"].tap()
        assertExists(text("Upload your syllabus"), "Syllabus upload not shown after entering details")
    }

    func testReturningUserGoesStraightToHomeWithFourTabs() {
        launch()
        for name in ["Home", "Cases", "Study", "Profile"] {
            XCTAssertTrue(app.tabBars.buttons[name].waitForExistence(timeout: 5), "Missing tab \(name)")
        }
        assertExists(text("Continue Learning"), "Home not shown")
        assertExists(text("Case of the Day"), "Case of the Day missing")
        assertExists(text("Quick Actions"), "Quick actions missing")
    }

    // MARK: Home

    func testCaseOfTheDayReadCaseOpensDetail() {
        launch()
        app.buttons["Read case"].firstMatch.tap()
        assertExists(app.navigationBars["Case Study"], "Read case should open the case study")
        assertExists(text("Case Analysis"), "IRAC / ISAC analysis missing from the case study")
    }

    func testStreakOnlyCountsAfterReadingACase() {
        launch()
        assertExists(button(containing: "Learning streak, 0 days"), "New user should have a 0-day streak")
        // Opening a case alone must not start a streak.
        app.buttons["Read case"].firstMatch.tap()
        assertExists(app.navigationBars["Case Study"], "Case study did not open")
        app.navigationBars.buttons.firstMatch.tap()
        assertExists(button(containing: "Learning streak, 0 days"), "Browsing a case must not count towards the streak")
        // Marking it as read does.
        app.buttons["Read case"].firstMatch.tap()
        app.buttons["Mark case as read"].tap()
        app.navigationBars.buttons.firstMatch.tap()
        assertExists(button(containing: "Learning streak, 1 days"), "Reading a case should start the streak")
        button(containing: "Learning streak").tap()
        assertExists(text("1 Day Streak"), "Streak sheet should open")
    }

    func testSavedTileOpensSavedCasesDirectly() {
        launch()
        app.buttons.matching(NSPredicate(format: "label CONTAINS 'Bookmark case'")).firstMatch.tap()
        let saved = button(containing: "1 saved cases")
        assertExists(saved, "Saved count did not update after bookmarking")
        saved.tap()
        assertExists(app.navigationBars["Saved Cases"], "Saved tile should open Saved Cases, not Profile")
        XCTAssertFalse(app.navigationBars["Profile"].exists)
    }

    // MARK: Cases

    func testCasesSearchFiltersAndLawyerSearch() {
        launch()
        tab("Cases")
        assertExists(text("Top Cases"), "Cases should open on the browse shelves")
        XCTAssertFalse(text("Case of the Day").exists, "Case of the Day belongs on Home only")

        tapChip("Supreme Court")
        assertExists(text("10 cases"), "Supreme Court filter count wrong")
        tapChip("Closed")
        assertExists(text("8 cases"), "Closed filter count wrong")
        tapChip("All")
        assertExists(text("Top Cases"), "All should return to the browse shelves")

        let search = app.searchFields.firstMatch
        assertExists(search, "Search field missing")
        search.tap()
        search.typeText("Indira Jaisingh")
        assertExists(text("1 case"), "Searching a lawyer should find Rupan Deol Bajaj")
        assertExists(textContaining("Rupan Deol Bajaj"), "Wrong case for lawyer search")

        search.buttons["Clear text"].firstMatch.tap()
        search.typeText("Victoria Gowri")
        assertExists(textContaining("Selvi"), "Searching a judge should find Selvi @ Saroja")
    }

    func testHighCourtChipAndSyllabusEmptyState() {
        launch()
        tab("Cases")
        tapChip("High Court")
        XCTAssertFalse(app.buttons["All High Courts"].exists, "High Court should be a plain chip, not a dropdown")
        assertExists(text("3 cases"), "Three High Court cases expected")
        tapChip("Syllabus")
        assertExists(textContaining("Upload your syllabus"), "Syllabus filter should explain that no syllabus is uploaded")
    }

    /// Practice Questions only appears once AI generation of this case's quiz succeeds, which
    /// needs a reachable local AI endpoint — not guaranteed in every environment this runs in.
    /// Full Case Study never depends on that, so it's the one thing asserted unconditionally.
    func testCaseDetailShowsFullCaseStudyAndOptionalPracticeQuestions() {
        launch()
        tab("Cases")
        assertExists(textContaining("Arnesh Kumar"), "Arnesh Kumar missing from list")
        textContaining("Arnesh Kumar").tap()
        assertExists(app.navigationBars["Case Study"], "Case detail not shown")
        let fullStudy = button(containing: "Full Case Study")
        scrollTo(fullStudy)
        assertExists(fullStudy, "Full case study link missing")

        let practice = button(containing: "Practice Questions")
        guard practice.waitForExistence(timeout: 10) else { return }
        scrollTo(practice)
        practice.tap()
        completeOpenQuiz()
        app.buttons["Done"].tap()
        assertExists(app.navigationBars["Case Study"], "Done should return to the case study")
    }

    // MARK: Study

    func testCasesUploadMenuOffersVaultUploads() {
        launch()
        tab("Cases")
        app.buttons["Upload document"].tap()
        assertExists(app.buttons["Choose File"], "Upload menu should offer Choose File")
        assertExists(app.buttons["Choose Photo"], "Upload menu should offer Choose Photo")
    }

    func testCasesUploadButtonIsVisibleInToolbar() {
        launch()
        tab("Cases")
        let upload = app.navigationBars["Cases"].buttons["Upload document"]
        assertExists(upload, "Upload should be a button in the Cases navigation bar, not hidden in the overflow menu")
        XCTAssertTrue(upload.isHittable, "Upload button should be tappable directly")
    }

    func testVaultEmptyStatePointsToAddButton() {
        launch()
        tab("Study")
        XCTAssertFalse(app.buttons["Open Vault"].exists, "Vault moved from Study to Profile")
        XCTAssertFalse(app.searchFields.firstMatch.exists, "Study should have no search bar")
        tab("Profile")
        button(containing: "Vault").tap()
        assertExists(text("Your Vault is empty"), "Vault empty state missing")
        assertExists(textContaining("add your first document"), "Hint pointing to + missing")
        XCTAssertFalse(app.buttons["Scan Document"].exists, "Duplicate buttons should be gone from the empty state")
        app.buttons["Upload to Vault"].tap()
        assertExists(app.buttons["Choose File"], "+ menu should offer Choose File")
        assertExists(app.buttons["Choose Photo"], "+ menu should offer Choose Photo")
    }

    func testSubjectAllCasesListsItsCases() {
        launch()
        tab("Study")
        button(containing: "Penal Code").tap()
        assertExists(text("12 bundled cases"), "Penal Code should have 12 cases")
        app.buttons["All cases"].tap()
        assertExists(app.navigationBars["Cases"], "All cases did not open")
        assertExists(textContaining("Arnesh Kumar"), "All cases should list the subject's cases")
        XCTAssertFalse(text("No Cases in This Filter").exists)
    }

    /// The guided plan's quiz step only has content once AI generation of the case's questions
    /// succeeds. Marking the case read, and the plan completing, must not depend on that —
    /// same guarantee a case with no questions at all always had.
    func testTodaysPlanMarksProgressRegardlessOfQuizAvailability() {
        launch()
        tab("Study")
        button(containing: "Study Planner").tap()
        assertExists(text("Weekly learning goal"), "Weekly goal missing")
        assertExists(text("0 of 5 active days this week"), "Weekly goal should start at 0")

        app.buttons["Start today's plan"].tap()
        // The bottom bar reads "Finish Case Study" once this case's quiz has finished
        // generating, or "Mark as Read" if that's still in flight — both trigger the same
        // action, and generation against a live AI endpoint can take a while.
        let finish = app.buttons.matching(NSPredicate(format: "label IN {'Finish Case Study', 'Mark as Read'}")).firstMatch
        assertExists(finish, "Plan should open the case study", timeout: 10)
        finish.tap()

        if app.alerts["Ready for the quiz?"].waitForExistence(timeout: 10) {
            app.alerts.buttons["Start Quiz"].tap()
            completeOpenQuiz()
            app.buttons["Finish Plan"].tap()
        }

        let back = button(containing: "Today's plan complete")
        assertExists(back, "Case study should show the plan as complete")
        back.tap()
        assertExists(textContaining("Today's plan is complete"), "Planner should mark today's plan complete")
        assertExists(text("1 of 5 active days this week"), "Weekly goal should count today")
        assertExists(app.buttons["Practise more questions"], "Primary button should change after the plan")
    }

    /// Before any case has generated questions, Critical Thinking's Random mode has nothing to
    /// pool from and must say so, rather than offering an empty quiz.
    func testCriticalThinkingShowsEmptyStateBeforeAnythingGenerated() {
        launch()
        tab("Study")
        button(containing: "Critical Thinking Quiz").tap()
        assertExists(textContaining("Open a case study to generate its questions first"),
                     "Empty state should explain how to get questions")
        XCTAssertFalse(app.buttons["Start Quiz"].isEnabled, "Start Quiz should stay disabled with nothing generated yet")
    }

    /// Same as above, for Subject-wise selection.
    func testSubjectWiseShowsEmptyStateBeforeAnythingGenerated() {
        launch()
        tab("Study")
        button(containing: "Critical Thinking Quiz").tap()
        app.buttons["Subject wise"].tap()
        assertExists(app.navigationBars["Subject Quiz"], "Subject quiz screen missing")
        assertExists(text("No Questions Here"), "Should show empty state before any case has generated questions")
    }

    /// Needs a live AI endpoint to generate IPC → BNS questions; skips the rest of the scenario
    /// if one isn't reachable rather than failing on an environment difference.
    func testLeavingAQuizMidwayAsksForConfirmation() {
        launch()
        tab("Study")
        button(containing: "Critical Thinking Quiz").tap()
        app.buttons["IPC → BNS"].tap()
        app.buttons["Start Quiz"].tap()
        let option = app.buttons["quizOption"].firstMatch
        guard option.waitForExistence(timeout: 15) else { return }
        sleep(1) // let the full-screen presentation finish, or the tap is dropped
        option.tap()
        XCTAssertTrue(app.buttons["Next"].isEnabled, "Choosing an answer should register")
        app.buttons["Close quiz"].tap()
        // iOS 26 shows this as a popover; its cancel action is "tap outside".
        assertExists(app.buttons["Leave Quiz"], "Leaving mid-quiz should ask first")
        XCTAssertTrue(app.buttons["quizOption"].firstMatch.exists, "The quiz should still be open behind the prompt")
        app.buttons["Leave Quiz"].tap()
        assertExists(app.buttons["Start Quiz"], "Leave should return to setup")
    }

    // MARK: Profile

    func testProfileCasesReadNameAndSignOut() {
        launch()
        tab("Profile")
        app.buttons["Cases read: 0"].tap()
        assertExists(text("No Cases Read Yet"), "Cases Read should open with an empty state")
        app.navigationBars.buttons.firstMatch.tap()

        XCTAssertFalse(text("Learning Streak").exists, "Learning Streak row should be removed")
        button(containing: "Add Your Name").tap()
        let name = app.textFields["Name"]
        assertExists(name, "Name field missing")
        name.tap()
        name.typeText("Priya Raman")
        app.navigationBars.buttons.firstMatch.tap()
        assertExists(text("Priya Raman"), "Profile should show the new name")

        tab("Home")
        assertExists(textContaining("Priya"), "Home greeting should use the name")

        tab("Profile")
        let signOut = app.buttons["Sign Out"].firstMatch
        for _ in 0..<4 { app.swipeUp() }
        assertExists(signOut, "Sign Out row missing")
        let tabBarTop = app.tabBars.firstMatch.frame.minY
        XCTAssertLessThan(signOut.frame.maxY, tabBarTop, "Sign Out should scroll clear of the tab bar")
        let rowFrame = signOut.frame
        signOut.tap()
        sleep(1)
        let candidates = app.buttons.matching(NSPredicate(format: "label == 'Sign Out'")).allElementsBoundByIndex
        let confirm = candidates.first { $0.frame != rowFrame }
        guard let confirm else {
            print("DIAG-SIGNOUT\n" + app.debugDescription)
            XCTFail("Sign out should ask for confirmation"); return
        }
        confirm.tap()
        if !text("CASEWISE").waitForExistence(timeout: 5) { print("DIAG-AFTER\n" + app.debugDescription) }
        assertExists(text("CASEWISE"), "Sign out should return to the welcome screen")
        app.buttons["Continue offline"].tap()
        assertExists(app.tabBars.buttons["Home"], "Continue offline should sign a returning user back in")
    }

    func testProfileRowsOpen() {
        launch()
        tab("Profile")
        for (row, check) in [("Quiz History", "quiz history"), ("Study Time", "today's activity"), ("Syllabus", "syllabus")] {
            let rowButton = button(containing: row)
            scrollTo(rowButton)
            rowButton.tap()
            let opened = app.staticTexts.containing(NSPredicate(format: "label CONTAINS[c] %@", check)).firstMatch
            XCTAssertTrue(opened.waitForExistence(timeout: 5), "\(row) did not open")
            tab("Profile") // tapping the selected tab returns to its root
            XCTAssertTrue(app.navigationBars["Profile"].waitForExistence(timeout: 5), "Could not return from \(row)")
        }
    }
}
