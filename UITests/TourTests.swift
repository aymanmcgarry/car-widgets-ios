import StoreKitTest
import XCTest

/// Walks through the app the way a person would.
final class TourTests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    func testNewPersonLooksAroundThenPicksAPhoto() {
        let opened = Date.now
        let app = start("-fresh")
        XCTAssertTrue(app.buttons["Choose a photo"].waitForExistence(timeout: 20))
        snap("01-first-open")
        app.buttons["Look around first"].tap()
        XCTAssertTrue(app.buttons["Use the clock"].waitForExistence(timeout: 5))
        snap("05-no-photo")
        XCTAssertFalse(app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'days to'")).firstMatch.exists, "No made-up deadline")
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "identifier == 'row-dates' AND label CONTAINS 'Add a date'")).firstMatch.exists)
        app.buttons["Add photo"].tap()
        let photo = app.images.matching(NSPredicate(format: "identifier CONTAINS 'PXGGridLayout' OR label BEGINSWITH 'Photo'")).firstMatch
        XCTAssertTrue(photo.waitForExistence(timeout: 20))
        sleep(2)
        snap("02-picker")
        photo.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        // In an iPad window the first tap can land while the photos still move.
        if !app.buttons["Looks good"].waitForExistence(timeout: 15), photo.exists {
            photo.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        }
        XCTAssertTrue(app.buttons["Looks good"].waitForExistence(timeout: 30))
        sleep(1)
        snap("03-fit")
        let top = app.buttons["Back"].firstMatch.frame.minY
        app.buttons["Looks good"].doubleTap()
        XCTAssertTrue(app.buttons["Add to my car or phone"].waitForExistence(timeout: 15))
        snap("04-home-own-photo")
        XCTAssertLessThan(Date.now.timeIntervalSince(opened), 120, "A new person sees their own widget within two minutes")
        tap(app.buttons["Settings"])
        XCTAssertTrue(app.buttons["Restore purchase"].waitForExistence(timeout: 5))
        XCTAssertEqual(top, app.buttons["Back"].firstMatch.frame.minY, accuracy: 3, "The first screen after Apple's picker stays clear of the clock too")
    }

    func testEveryScreen() throws {
        let app = start("-demo", "-nostore")
        try visitEveryScreen(app) { snap($0) }
    }

    func testEveryScreenWithTheLargestText() throws {
        let app = start("-demo", "-nostore", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL")
        try visitEveryScreen(app) { snap("large-\($0)") }
    }

    func testFittingACarThatWasCutOut() {
        let app = start("-demo", "-fit")
        XCTAssertTrue(app.buttons["Night glow"].waitForExistence(timeout: 20))
        snap("03-fit-night")
        app.descendants(matching: .any)["Your photo in the widget"].firstMatch.swipeLeft()
        reveal(app.buttons["Violet"], above: app.buttons["Looks good"], from: app.staticTexts["Scene"])
        app.buttons["Violet"].tap()
        snap("03-fit-moved")
        // A phone call or another app in between changes nothing.
        XCUIDevice.shared.press(.home)
        sleep(1)
        app.activate()
        XCTAssertTrue(app.buttons["Violet"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["Violet"].isSelected)
        app.buttons["Northern lights, part of Plus"].tap()
        XCTAssertTrue(app.buttons["Use it with Plus"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Looks good"].exists)
        snap("03-fit-locked")
        app.buttons["My own"].tap()
        snap("03-fit-own")
        app.buttons["Looks good"].tap()
        XCTAssertTrue(app.buttons["Add to my car or phone"].waitForExistence(timeout: 15))
        snap("03-fit-saved")
        // The scene can be changed later, without picking the photo again.
        app.buttons["row-photo"].tap()
        tap(app.buttons["Change the scene or fit"])
        XCTAssertTrue(app.buttons["My own"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["My own"].isSelected)
    }

    func testWordsSurviveClosingTheApp() {
        let app = start("-demo", "-plus")
        tap(app.buttons["row-name"], timeout: 20)
        let field = app.textFields["Your car’s name"]
        XCTAssertTrue(tap(field))
        field.typeText(" Two")
        XCTAssertEqual(field.value as? String, "Midnight Two")
        XCUIDevice.shared.press(.home)
        // The system only closes apps that are in the background, and an iPad takes longer to put them there.
        let isAway = app.wait(for: .runningBackground, timeout: 10) || app.state == .runningBackgroundSuspended
        XCTAssertTrue(isAway, "State \(app.state.rawValue)")
        sleep(2)
        app.terminate()
        app.launchArguments = []
        app.launch()
        XCTAssertTrue(app.staticTexts["Midnight Two"].firstMatch.waitForExistence(timeout: 20))
        XCTAssertTrue(app.buttons["Add to my car or phone"].exists, "The photo is still there")
    }

    func testPlusWithTwentyPhotos() {
        let app = start("-demo", "-plus", "-many")
        tap(app.buttons["row-photo"], timeout: 30)
        let full = app.buttons["All 20 photos added"]
        XCTAssertTrue(full.waitForExistence(timeout: 10))
        XCTAssertFalse(full.isEnabled)
        snap("plus-20-photos")
        app.swipeUp(velocity: .fast)
        app.swipeDown(velocity: .fast)
        app.buttons["Remove photo"].firstMatch.tap()
        sleep(1)
        snap("plus-remove-photo")
        // The crosses on the photos have the same label as the button in the question.
        app.buttons.matching(NSPredicate(format: "label == 'Remove photo' AND identifier != 'xmark'")).firstMatch.tap()
        XCTAssertTrue(app.buttons["Add a photo"].waitForExistence(timeout: 5))
        goBack(app)
        tap(app.buttons["row-clock"])
        XCTAssertTrue(app.buttons["Dial"].waitForExistence(timeout: 5))
        for style in ["Dial", "Digits", "Bar", "Gauge", "Flip", "Orbit", "Date"] {
            bringIn(app.buttons[style], app)
            app.buttons[style].tap()
            snap("plus-clock-\(style)")
        }
        app.buttons["Mint"].tap()
        app.buttons["Save"].tap()
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label CONTAINS 'Date style'")).firstMatch.waitForExistence(timeout: 5))
        snap("plus-home")
    }

    func testDates() {
        let app = start("-demo", "-plus", "-many")
        XCTAssertTrue(app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS '3 days late'")).firstMatch.waitForExistence(timeout: 30))
        tap(app.buttons["row-dates"])
        XCTAssertTrue(app.buttons["Oil change, done"].waitForExistence(timeout: 5))
        snap("dates-late")
        app.buttons["Oil change, done"].tap()
        XCTAssertTrue(app.buttons["Oil change, done"].waitForNonExistence(timeout: 5))
        XCTAssertTrue(app.descendants(matching: .any)["12 days to Registration"].firstMatch.exists, "The next one takes its place")
        snap("dates-after-done")
        app.buttons["Add a date"].tap()
        XCTAssertTrue(tap(app.buttons["Insurance"]))
        XCTAssertEqual(app.textFields["What is it?"].value as? String, "Insurance")
        snap("dates-new")
        app.buttons["Save"].tap()
        let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Insurance'")).firstMatch
        XCTAssertTrue(tap(row))
        XCTAssertTrue(app.buttons["Delete this date"].waitForExistence(timeout: 6))
        reveal(app.buttons["Delete this date"], above: app.buttons["Save"], from: app.staticTexts["Date"].firstMatch)
        XCTAssertTrue(tap(app.buttons["Delete this date"]))
        XCTAssertTrue(tap(app.buttons["Delete"]))
        XCTAssertTrue(row.waitForNonExistence(timeout: 5))
    }

    /// Thailand counts years differently, and Germany uses 24 hours.
    func testOtherPlaces() {
        var app = start("-demo", "-plus", "-AppleLocale", "th_TH@calendar=buddhist")
        tap(app.buttons["row-dates"], timeout: 20)
        XCTAssertTrue(app.descendants(matching: .any)["12 days to Registration"].firstMatch.waitForExistence(timeout: 10))
        snap("place-thailand")
        app.terminate()
        app = start("-demo", "-plus", "-AppleLocale", "de_DE")
        tap(app.buttons["row-clock"], timeout: 20)
        XCTAssertTrue(app.buttons["Save"].waitForExistence(timeout: 10))
        snap("place-germany")
    }

    func testNoStore() {
        let app = start("-demo", "-nostore")
        tap(app.buttons["row-name"], timeout: 20)
        tap(app.buttons["Add it with Plus"])
        XCTAssertTrue(app.buttons["Try again"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["buy"].exists)
        app.buttons["Restore"].tap()
        XCTAssertTrue(app.alerts.firstMatch.waitForExistence(timeout: 5))
        app.alerts.buttons["OK"].tap()
    }

    private func sayItWorkedInTheCar(_ app: XCUIApplication) {
        tap(app.buttons["Add to my car or phone"], timeout: 20)
        tap(app.buttons["In my car. Needs CarPlay and iOS 26 or later"])
        XCTAssertTrue(tap(app.buttons["It worked"]))
        XCTAssertTrue(app.buttons["Settings"].waitForExistence(timeout: 5))
    }

    func testPlusOpensByItselfOnlyOnce() throws {
        let session = try SKTestSession(configurationFileNamed: "Plus")
        session.resetToDefaultState()
        session.clearTransactions()
        let app = start("-demo", "-once")
        XCTAssertFalse(app.buttons["buy"].waitForExistence(timeout: 6), "Not before a widget is in place")
        sayItWorkedInTheCar(app)
        XCTAssertTrue(app.buttons["buy"].waitForExistence(timeout: 20))
        snap("19-plus-once")
        app.buttons["Close"].tap()
        XCTAssertTrue(app.buttons["Add to my car or phone"].waitForExistence(timeout: 5), "Closing leads back to their widgets")
        sayItWorkedInTheCar(app)
        XCTAssertFalse(app.buttons["buy"].waitForExistence(timeout: 6), "Never a second time")
        app.terminate()
        app.launchArguments = []
        app.launch()
        sayItWorkedInTheCar(app)
        XCTAssertFalse(app.buttons["buy"].waitForExistence(timeout: 6), "Also not after opening the app again")
    }

    func testPlusDoesNotOpenByItselfWithoutAPrice() {
        let app = start("-demo", "-once", "-nostore")
        sayItWorkedInTheCar(app)
        XCTAssertFalse(app.buttons["Restore"].waitForExistence(timeout: 6))
    }

    func testBuyingPlusFromTheName() throws {
        let session = try SKTestSession(configurationFileNamed: "Plus")
        session.resetToDefaultState()
        session.clearTransactions()
        session.disableDialogs = true
        defer { session.clearTransactions() }
        let app = start("-demo")
        tap(app.buttons["row-name"], timeout: 20)
        tap(app.buttons["Add it with Plus"])
        let buy = app.buttons["buy"]
        let isReady = buy.waitForExistence(timeout: 15)
        snap("13-plus-price")
        XCTAssertTrue(isReady)
        XCTAssertTrue(buy.label.contains("$19.99 a year"))
        XCTAssertTrue(app.staticTexts["Renews every year until you cancel."].exists)
        XCTAssertTrue(app.buttons["yearly"].label.contains("$19.99"))
        let row = app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH 'Dates to remember'")).firstMatch
        XCTAssertLessThan(row.frame.maxY, app.buttons["yearly"].frame.minY, "Three things Plus gives show above the prices, also on a small iPhone")
        app.buttons["monthly"].tap()
        XCTAssertTrue(app.buttons["monthly"].label.contains("$4.99"))
        XCTAssertTrue(buy.label.contains("$4.99 a month"))
        snap("13-plus-price-month")
        XCTAssertTrue(app.staticTexts["Renews every month until you cancel."].exists)
        XCTAssertTrue(app.links["Terms"].exists || app.buttons["Terms"].exists)
        XCTAssertTrue(app.buttons["Restore"].exists && app.buttons["Privacy"].exists && app.buttons["Close"].exists)
        buy.tap()
        XCTAssertTrue(app.buttons["Add Name to my screen"].waitForExistence(timeout: 20))
        snap("15-plus-is-on")
        app.buttons["Settings"].tap()
        XCTAssertTrue(app.buttons["Restore purchase"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Get Plus"].exists)
        XCTAssertTrue(app.buttons["Manage plan"].exists)
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Renews '")).firstMatch.exists)
        snap("17-settings-plus")
    }
}
