import XCTest

/// Drives SpringBoard to add the Case of the Day widget and open a case from it.
///
/// SpringBoard's edit-mode and widget-gallery UI belongs to iOS, not CaseWise, so these tests
/// can break across iOS releases. They are written against the iOS 26 Simulator.
@MainActor
final class CaseOfTheDayWidgetUITests: XCTestCase {
    private let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
    /// The Home Screen and gallery list widgets under the app's display name.
    private let appDisplayName = "com.srmist.casewise"

    override func setUp() {
        continueAfterFailure = false
    }

    /// Placed widgets: SpringBoard icons for this app whose value contains "Widget".
    private var placedWidgets: XCUIElementQuery {
        springboard.icons.matching(NSPredicate(format: "label == %@ AND value CONTAINS 'Widget'", appDisplayName))
    }

    private func returnToHomeScreen() {
        for name in ["Close", "Done"] where springboard.buttons[name].exists {
            springboard.buttons[name].tap()
        }
        XCUIDevice.shared.press(.home)
        sleep(1)
    }

    /// Opens the widget gallery entry for CaseWise and adds the widget on `page` (0 small, 1 medium).
    private func addWidget(page: Int) {
        returnToHomeScreen()
        springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.6)).press(forDuration: 1.5)
        let edit = springboard.buttons["Edit"]
        XCTAssertTrue(edit.waitForExistence(timeout: 5), "Home Screen edit mode didn't start")
        edit.tap()
        let addWidget = springboard.buttons["Add Widget"]
        XCTAssertTrue(addWidget.waitForExistence(timeout: 5), "Edit menu has no Add Widget")
        addWidget.tap()

        let search = springboard.searchFields["Search Widgets"]
        XCTAssertTrue(search.waitForExistence(timeout: 5), "Widget gallery didn't open")
        search.tap()
        search.typeText("Case")
        let entry = springboard.cells[appDisplayName]
        XCTAssertTrue(entry.waitForExistence(timeout: 5), "CaseWise isn't listed in the widget gallery")
        entry.tap()

        let small = springboard.buttons["\(appDisplayName), Case of the Day"]
        XCTAssertTrue(small.waitForExistence(timeout: 5), "Case of the Day preview missing from the gallery")
        if page == 1 {
            small.swipeLeft()
            sleep(1)
        }
        let add = springboard.buttons[" Add Widget"]
        XCTAssertTrue(add.waitForExistence(timeout: 5))
        add.tap()
        sleep(2)
        if springboard.buttons["Done"].exists { springboard.buttons["Done"].tap() }
        sleep(1)
    }

    func testAddSmallAndMediumWidgetsToHomeScreen() {
        // Launch once so the app selects today's case and saves it to the App Group.
        let app = XCUIApplication()
        app.launch()
        sleep(3)
        app.terminate()

        // Widgets from an earlier run only appear once the Home Screen has settled.
        returnToHomeScreen()
        _ = placedWidgets.firstMatch.waitForExistence(timeout: 5)
        let before = placedWidgets.count
        addWidget(page: 0)
        addWidget(page: 1)
        returnToHomeScreen()
        XCTAssertEqual(placedWidgets.count, before + 2, "Expected a small and a medium Case of the Day widget")
    }

    func testTappingWidgetOpensTodaysCaseStudy() throws {
        returnToHomeScreen()
        let widget = placedWidgets.firstMatch
        guard widget.waitForExistence(timeout: 5) else {
            throw XCTSkip("Add the Case of the Day widget first (testAddSmallAndMediumWidgetsToHomeScreen).")
        }
        widget.tap()

        let app = XCUIApplication()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 10), "Tapping the widget didn't open CaseWise")
        XCTAssertTrue(app.staticTexts["Case Study"].waitForExistence(timeout: 10), "CaseStudyView didn't open")
        // Printed so the run can be compared with the App Group payload the widget displayed.
        let title = app.staticTexts.matching(NSPredicate(format: "label CONTAINS ' v. '")).firstMatch
        XCTAssertTrue(title.waitForExistence(timeout: 5), "Case title missing from CaseStudyView")
        print("CASE_STUDY_TITLE: \(title.label)")
    }

    /// Widget links while the app is running: a known case opens, unknown or malformed ones alert.
    func testWidgetLinksWhileRunning() throws {
        if springboard.buttons["Cancel"].exists { springboard.buttons["Cancel"].tap() }
        let app = XCUIApplication()
        app.launchArguments = ["-casewise.syllabus.onboardingCompleted", "YES"]
        app.launch()
        XCTAssertTrue(app.tabBars.buttons["Home"].waitForExistence(timeout: 10))
        app.tabBars.buttons["Cases"].tap()

        app.open(try XCTUnwrap(URL(string: "casewise://case/case004?source=widget")))
        XCTAssertTrue(app.staticTexts["Case Study"].waitForExistence(timeout: 10), "Known case didn't open")
        XCTAssertTrue(app.staticTexts["K. N. Mehra v. The State of Rajasthan"].exists)
        app.buttons.element(boundBy: 0).tap() // CaseStudyView's back chevron
        XCTAssertTrue(app.tabBars.buttons["Home"].waitForExistence(timeout: 5), "Back didn't return to the tabs")

        app.open(try XCTUnwrap(URL(string: "casewise://case/case999")))
        let alert = app.alerts["Case Unavailable"]
        XCTAssertTrue(alert.waitForExistence(timeout: 5), "Missing case didn't alert")
        XCTAssertTrue(alert.staticTexts["This case is no longer in your CaseWise library."].exists)
        alert.buttons["OK"].tap()

        app.open(try XCTUnwrap(URL(string: "casewise://case/")))
        XCTAssertTrue(alert.waitForExistence(timeout: 5), "Malformed link didn't alert")
        XCTAssertTrue(alert.staticTexts["This link doesn't point to a case in CaseWise."].exists)
        alert.buttons["OK"].tap()
        XCTAssertFalse(app.staticTexts["Case Study"].exists)
    }
}
