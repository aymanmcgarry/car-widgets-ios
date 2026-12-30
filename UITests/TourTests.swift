import StoreKitTest
import XCTest

/// Walks through the app the way a person would.
final class TourTests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    func testNewPersonLooksAroundThenPicksAPhoto() {
        let opened = Date.now
        let app = start("-fresh")
        XCTAssertTrue(app.buttons[t("Choose a photo")].waitForExistence(timeout: 20))
        snap("01-first-open")
        app.buttons[t("Look around first")].tap()
        XCTAssertTrue(app.buttons[t("Use the clock")].waitForExistence(timeout: 5))
        snap("05-no-photo")
        XCTAssertFalse(app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS '\(t("days to"))'")).firstMatch.exists, "No made-up deadline")
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "identifier == 'row-dates' AND label CONTAINS '\(t("Add a date"))'")).firstMatch.exists)
        app.buttons[t("Add photo")].tap()
        let photo = app.images.matching(NSPredicate(format: "identifier CONTAINS 'PXGGridLayout' OR label BEGINSWITH '\(t("Photo"))'")).firstMatch
        XCTAssertTrue(photo.waitForExistence(timeout: 60))
        sleep(2)
        snap("02-picker")
        photo.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        // On an iPad the app is a window in the middle of the screen. Apple's photo page gives its places from the
        // window's corner, so a tap can land beside the window. Tap from our own window then, or from the screen's corner.
        let screen = XCUIApplication(bundleIdentifier: "com.apple.springboard"), window = app.windows.firstMatch
        for corner in [window, screen] where !app.buttons[t("Looks good")].waitForExistence(timeout: 12) && photo.exists {
            let side = corner == screen ? max(0, (screen.frame.width - window.frame.width) / 2) : 0
            corner.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: side + photo.frame.midX, dy: photo.frame.midY)).tap()
        }
        XCTAssertTrue(app.buttons[t("Looks good")].waitForExistence(timeout: 30))
        sleep(1)
        snap("03-fit")
        let top = app.buttons[t("Back")].firstMatch.frame.minY
        app.buttons[t("Looks good")].doubleTap()
        XCTAssertTrue(app.buttons[t("Add to my car or phone")].waitForExistence(timeout: 15))
        snap("04-home-own-photo")
        XCTAssertLessThan(Date.now.timeIntervalSince(opened), 120, "A new person sees their own widget within two minutes")
        tap(app.buttons[t("Settings")])
        XCTAssertTrue(app.buttons[t("Restore purchase")].waitForExistence(timeout: 5))
        XCTAssertEqual(top, app.buttons[t("Back")].firstMatch.frame.minY, accuracy: 3, "The first screen after Apple's picker stays clear of the clock too")
    }

    func testEveryScreen() throws {
        let app = start("-demo", "-nostore")
        try visitEveryScreen(app) { snap($0); checkEnd(of: $0, app) }
        checkEnd(of: "04-home", app, last: app.buttons["row-news"], above: app.buttons[t("Add to my car or phone")])
    }

    func testEveryScreenWithTheLargestText() throws {
        let app = start("-demo", "-nostore", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL")
        try visitEveryScreen(app) { snap("large-\($0)"); checkEnd(of: $0, app) }
        checkEnd(of: "04-home", app, last: app.buttons["row-news"], above: app.buttons[t("Add to my car or phone")])
    }

    /// Two quick taps on the way back lead two pages back, every time.
    func testGoingBackQuickly() {
        let app = start("-demo", "-nostore")
        XCTAssertTrue(tap(app.buttons[t("Add to my car or phone")], timeout: 30))
        let car = app.buttons[t("In my car. Needs CarPlay and iOS 26 or later")]
        for round in 1...5 {
            XCTAssertTrue(tap(car, timeout: 10), "Round \(round)")
            XCTAssertTrue(tap(app.buttons[t("I don’t see it")], timeout: 10), "Round \(round)")
            XCTAssertTrue(app.staticTexts[t("Not showing up?")].waitForExistence(timeout: 10), "Round \(round): the page did not open")
            app.swipeUp()  // a tap on Back must not only scroll the page up again
            goBack(app)
            goBack(app)
            XCTAssertTrue(car.waitForExistence(timeout: 10), "Round \(round): not back where it started")
            XCTAssertFalse(app.staticTexts[t("Not showing up?")].exists, "Round \(round): the page came back")
        }
    }

    /// A tap on the clock scrolls a page up, as in every iPhone app.
    func testATapAtTheTopScrollsUp() throws {
        let app = start("-demo", "-nostore")
        let settings = app.buttons[t("Settings")], window = app.windows.firstMatch
        XCTAssertTrue(settings.waitForExistence(timeout: 30))
        try XCTSkipIf(settings.frame.minY < 20 || window.frame.minY > 0, "No clock above the app here")
        let start = settings.frame.minY
        // On a small iPhone the button leaves the screen altogether.
        func hasMoved() -> Bool { !settings.exists || settings.frame.minY < start - 3 }  // on a tall iPhone it moves only a little
        func tapTheTop(_ height: CGFloat) {
            // On a busy Mac a quick swipe can get lost, so the finger drags the page, as everywhere else in these tests.
            for _ in 0..<4 where !hasMoved() {
                let finger = window.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.6))
                finger.press(forDuration: 0.05, thenDragTo: finger.withOffset(CGVector(dx: 0, dy: -200)))
                sleep(1)
            }
            XCTAssertTrue(hasMoved(), "The page did not move: Settings at \(settings.exists ? settings.frame : .null), was at \(start), window \(window.frame)")
            window.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: window.frame.width / 2, dy: height)).tap()
            sleep(2)
        }
        tapTheTop(10)
        XCTAssertTrue(settings.waitForExistence(timeout: 5), "The page did not go up")
        XCTAssertEqual(settings.frame.minY, start, accuracy: 1)
        // On the black island in the middle it is up to iOS. Only noted.
        tapTheTop(35)
        print("PLAN a tap on the island scrolls up: \(!hasMoved())")
    }

    func testFittingACarThatWasCutOut() {
        let app = start("-demo", "-fit")
        XCTAssertTrue(app.buttons[t("Night glow")].waitForExistence(timeout: 20))
        snap("03-fit-night")
        app.descendants(matching: .any)[t("Your photo in the widget")].firstMatch.swipeLeft()
        reveal(app.buttons[t("Violet")], above: app.buttons[t("Looks good")], from: app.staticTexts[t("Scene")])
        app.buttons[t("Violet")].tap()
        snap("03-fit-moved")
        // A phone call or another app in between changes nothing.
        XCUIDevice.shared.press(.home)
        sleep(1)
        app.activate()
        XCTAssertTrue(app.buttons[t("Violet")].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons[t("Violet")].isSelected)
        // A place with a road looks different for a car that is seen from the front.
        bringIn(app.buttons[t("Track day")], app)
        app.buttons[t("Track day")].tap()
        XCTAssertTrue(app.buttons[t("From the side")].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons[t("From the side")].isSelected, "The sample car is seen from the side")
        snap("03-fit-track")
        // On a short screen the choice starts under the button at the bottom.
        reveal(app.buttons[t("From the front")], above: app.buttons[t("Looks good")], from: app.staticTexts[t("Scene")])
        app.buttons[t("From the front")].tap()
        XCTAssertTrue(app.buttons[t("From the front")].isSelected)
        snap("03-fit-track-front")
        for place in ["Ocean drive", "Showroom"] {
            let button = app.buttons[t("\(place), part of Plus")]
            bringIn(button, app)
            button.tap()
            snap("03-fit-\(place)")
        }
        bringIn(app.buttons[t("Northern lights, part of Plus")], app)
        app.buttons[t("Northern lights, part of Plus")].tap()
        XCTAssertTrue(app.buttons[t("Use it with Plus")].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons[t("Looks good")].exists)
        snap("03-fit-locked")
        bringIn(app.buttons[t("My own")], app)
        app.buttons[t("My own")].tap()
        snap("03-fit-own")
        checkEnd(of: "03-fit", app, last: app.buttons[t("White")], above: app.buttons[t("Looks good")])
        app.buttons[t("Looks good")].tap()
        XCTAssertTrue(app.buttons[t("Add to my car or phone")].waitForExistence(timeout: 15))
        snap("03-fit-saved")
        // The scene can be changed later, without picking the photo again.
        openRow("photo", app)
        tap(app.buttons[t("Change the scene or fit")])
        XCTAssertTrue(app.buttons[t("My own")].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons[t("My own")].isSelected)
    }

    private func closeAndOpenAgain(_ app: XCUIApplication) {
        // The system only closes apps that are in the background. On an iPad the first press can be missed while the keyboard moves.
        // If windows stay open next to each other, another app takes over.
        var isAway = false
        for turn in 1...3 where !isAway {
            if turn < 3 { XCUIDevice.shared.press(.home) } else { XCUIApplication(bundleIdentifier: "com.apple.Preferences").activate() }
            isAway = app.wait(for: .runningBackground, timeout: 10) || app.state == .runningBackgroundSuspended
            if !isAway { snap("still-open-\(turn)") }
        }
        XCTAssertTrue(isAway, "State \(app.state.rawValue)")
        sleep(2)
        app.terminate()
        app.launchArguments = []
        app.launch()
    }

    func testWordsSurviveClosingTheApp() {
        let app = start("-demo", "-plus")
        openRow("photo", app)
        tap(app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", t("Time, date and name"))).firstMatch)
        let field = app.textFields[t("Your car’s name")]
        XCTAssertTrue(tap(field))
        field.typeText(" Two")
        XCTAssertEqual(field.value as? String, t("Midnight") + " Two")
        closeAndOpenAgain(app)
        XCTAssertTrue(app.staticTexts[t("Midnight") + " Two"].firstMatch.waitForExistence(timeout: 20))
        XCTAssertTrue(app.buttons[t("Add to my car or phone")].exists, "The photo is still there")
    }

    func testATypedDateSurvivesClosingTheApp() {
        let app = start("-demo", "-plus")
        openRow("dates", app)
        XCTAssertTrue(tap(app.buttons[t("Add a date")]))
        let field = app.textFields[t("What is it?")]
        XCTAssertTrue(tap(field))
        field.typeText("Polish")
        XCTAssertEqual(field.value as? String, "Polish")
        closeAndOpenAgain(app)
        XCTAssertTrue(openRow("dates", app))
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Polish'")).firstMatch.waitForExistence(timeout: 10), "Without tapping Save")
    }

    func testDeletingEverythingAsksFirst() {
        let app = start("-demo", "-plus")
        XCTAssertTrue(tap(app.buttons[t("Settings")], timeout: 30))
        let made = app.buttons[t("Save what I typed")], delete = app.buttons[t("Delete everything I made")]
        XCTAssertTrue(made.waitForExistence(timeout: 10))
        app.swipeUp()
        XCTAssertTrue(tap(delete))
        XCTAssertTrue(app.alerts.buttons[t("Cancel")].waitForExistence(timeout: 5))
        snap("17-delete-everything")
        app.alerts.buttons[t("Cancel")].tap()
        XCTAssertTrue(app.alerts.firstMatch.waitForNonExistence(timeout: 5))
        XCTAssertTrue(made.exists, "Cancel keeps everything")
        XCTAssertTrue(tap(delete))
        XCTAssertTrue(tap(app.alerts.buttons[t("Delete")]))
        XCTAssertTrue(made.waitForNonExistence(timeout: 5), "Nothing is left to save")
    }

    func testPlusWithTwentyPhotos() {
        let app = start("-demo", "-plus", "-many")
        openRow("photo", app, timeout: 30)
        let full = app.buttons[t("All 20 photos added")]
        XCTAssertTrue(full.waitForExistence(timeout: 10))
        XCTAssertFalse(full.isEnabled)
        snap("plus-20-photos")
        app.swipeUp(velocity: .fast)
        app.swipeDown(velocity: .fast)
        app.buttons[t("Remove photo")].firstMatch.tap()
        sleep(1)
        snap("plus-remove-photo")
        // The crosses on the photos have the same label as the button in the question.
        app.buttons.matching(NSPredicate(format: "label == '\(t("Remove photo"))' AND identifier != 'xmark'")).firstMatch.tap()
        XCTAssertTrue(app.buttons[t("Add a photo")].waitForExistence(timeout: 5))
        goBack(app)
        openRow("clock", app)
        XCTAssertTrue(app.buttons[t("Dial")].waitForExistence(timeout: 5))
        for style in ["Dial", "Digits", "Bar", "Gauge", "Flip", "Orbit", "Date"] {
            bringIn(app.buttons[t(style)], app)
            app.buttons[t(style)].tap()
            snap("plus-clock-\(style)")
        }
        app.buttons[t("Mint")].tap()
        app.buttons[t("Save")].tap()
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label CONTAINS '\(t("Date style"))'")).firstMatch.waitForExistence(timeout: 5))
        snap("plus-home")
    }

    func testDates() {
        let app = start("-demo", "-plus", "-many")
        XCTAssertTrue(app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS '\(t("3 days late"))'")).firstMatch.waitForExistence(timeout: 30))
        openRow("dates", app)
        XCTAssertTrue(app.buttons[t("Oil change, done")].waitForExistence(timeout: 5))
        snap("dates-late")
        app.buttons[t("Oil change, done")].tap()
        XCTAssertTrue(app.buttons[t("Oil change, done")].waitForNonExistence(timeout: 5))
        XCTAssertTrue(app.descendants(matching: .any)[t("12 days to Registration")].firstMatch.exists, "The next one takes its place")
        snap("dates-after-done")
        app.buttons[t("Add a date")].tap()
        XCTAssertTrue(tap(app.buttons[t("Insurance")]))
        XCTAssertEqual(app.textFields[t("What is it?")].value as? String, t("Insurance"))
        snap("dates-new")
        app.buttons[t("Save")].tap()
        let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH '\(t("Insurance"))'")).firstMatch
        XCTAssertTrue(tap(row))
        XCTAssertTrue(app.buttons[t("Delete this date")].waitForExistence(timeout: 6))
        reveal(app.buttons[t("Delete this date")], above: app.buttons[t("Save")], from: app.staticTexts[t("Date")].firstMatch)
        XCTAssertTrue(tap(app.buttons[t("Delete this date")]))
        XCTAssertTrue(tap(app.buttons[t("Delete")]))
        XCTAssertTrue(row.waitForNonExistence(timeout: 5))
    }

    /// A drive from start to stop in the app, then a parked car. Both show on the main screen and are still there after closing the app.
    func testADriveAndAParkedCar() {
        let app = start("-demo")
        XCTAssertTrue(openRow("drive", app, timeout: 30))
        XCTAssertTrue(tap(app.buttons[t("Start drive")]))
        XCTAssertTrue(app.buttons[t("Stop drive")].waitForExistence(timeout: 5))
        let driving = app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH 'Driving for'")).firstMatch
        XCTAssertTrue(driving.exists, "The widget counts")
        snap("20-drive-on")
        closeAndOpenAgain(app)
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "identifier == 'row-drive' AND label CONTAINS 'Driving since'")).firstMatch.waitForExistence(timeout: 20))
        XCTAssertTrue(openRow("parking", app))
        let field = app.textFields[t("Where is your car?")]
        XCTAssertTrue(tap(field))
        field.typeText("Level 2, B7\n")
        XCTAssertTrue(tap(app.buttons.matching(NSPredicate(format: "label BEGINSWITH '1 hr'")).firstMatch))
        XCTAssertTrue(app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH 'Level 2, B7. 1 hour'")).firstMatch.waitForExistence(timeout: 5))
        snap("21-parking-on")
        tap(app.buttons[t("Save")])
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "identifier == 'row-parking' AND label CONTAINS 'Level 2, B7'")).firstMatch.waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["row-drive"].label.contains("Driving since"), "Parking ends the drive")
        snap("21-parking-home")
        openRow("parking", app)
        XCTAssertTrue(tap(app.buttons[t("End parking")].firstMatch))
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "identifier == 'row-parking' AND label CONTAINS 'Your spot and the meter'")).firstMatch.waitForExistence(timeout: 5))
    }

    /// Both can be filled in with Plus, show what was typed, and can be emptied again.
    func testServiceAndCarFacts() {
        let app = start("-demo", "-plus")
        XCTAssertTrue(openRow("service", app, timeout: 30))
        let mileage = app.textFields[t("At what mileage?")]
        XCTAssertTrue(tap(mileage))
        mileage.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 8) + "71250")
        XCTAssertTrue(app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH 'Oil change, 71,250 mi, Front 35 psi'")).firstMatch.waitForExistence(timeout: 5))
        snap("22-service-typed")
        let front = app.textFields[t("Front tires")]
        mileage.typeText("\n")
        reveal(front, above: app.buttons[t("Save")], from: app.staticTexts[t("Next service")])
        XCTAssertTrue(tap(front))
        front.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 12) + "38 psi")
        XCTAssertTrue(app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'Front 38 psi, Rear 33 psi'")).firstMatch.waitForExistence(timeout: 5))
        snap("23-facts-typed")
        tap(app.buttons[t("Save")])
        XCTAssertTrue(openRow("service", app))
        XCTAssertEqual(mileage.value as? String, "71250", "It was saved")
        XCTAssertTrue(tap(mileage))
        mileage.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 8))
        tap(app.buttons[t("Save")])
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "identifier == 'row-service' AND label CONTAINS 'Next service, tires, fuel and height'")).firstMatch.waitForExistence(timeout: 5), "Emptied again")
        snap("22-service-empty")
    }

    /// Apple's question comes only after a tap. A no is answered with the way to the settings.
    func testWeather() {
        let app = start("-demo", "-nostore")
        app.resetAuthorizationStatus(for: .location)
        app.launch()
        XCTAssertTrue(openRow("weather", app, timeout: 30))
        let home = XCUIApplication(bundleIdentifier: "com.apple.springboard"), refuse = home.alerts.buttons.element(boundBy: 2)
        XCTAssertTrue(app.buttons[t("Show my weather")].waitForExistence(timeout: 10))
        XCTAssertFalse(home.alerts.firstMatch.waitForExistence(timeout: 3), "Nobody asked for it yet")
        snap("24-weather")
        // On a small iPhone the button starts under the one that stays at the bottom.
        reveal(app.buttons[t("Show my weather")], above: app.staticTexts[t("Try it as long as you like. Plus lets you add it to your car or phone.")], from: app.windows.firstMatch)
        app.buttons[t("Show my weather")].tap()
        XCTAssertTrue(home.alerts.firstMatch.waitForExistence(timeout: 10), "Apple asks for the location")
        snap("24-weather-question")
        refuse.tap()
        XCTAssertTrue(app.buttons[t("Open iPhone Settings")].waitForExistence(timeout: 10))
        snap("24-weather-refused")
        app.terminate()
        let snowy = start("-demo", "-plus", "-weather", "snow")
        XCTAssertTrue(openRow("weather", snowy, timeout: 30))
        XCTAssertTrue(snowy.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", t("Weather") + ", ")).firstMatch.waitForExistence(timeout: 10))
        snap("24-weather-snow")
        checkEnd(of: "24-weather-snow", snowy, last: snowy.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", t("Where this weather comes from"))).firstMatch, above: snowy.buttons[t("Add to my car or phone")])
    }

    /// Without Plus every widget can be tried, and the way to Plus is open before anything is typed.
    func testNothingHasToBeTypedBeforePlus() {
        let app = start("-demo", "-empty", "-nostore")
        XCTAssertTrue(openRow("service", app, timeout: 30))
        let title = app.textFields[t("What is due?")]
        XCTAssertTrue(tap(title))
        title.typeText("Brakes\n")
        XCTAssertTrue(app.descendants(matching: .any)["Brakes, 62,500 mi"].firstMatch.waitForExistence(timeout: 5), "The example stays until there is a mileage")
        app.buttons[t("Kilometers")].tap()
        XCTAssertTrue(app.descendants(matching: .any)["Brakes, 62,500 km"].firstMatch.waitForExistence(timeout: 5))
        snap("22-service-first")
        goBack(app)
        for kind in ["service"] {
            XCTAssertTrue(openRow(kind, app))
            snap("empty-\(kind)")
            let plus = app.buttons[t("Add it with Plus")]
            XCTAssertTrue(plus.waitForExistence(timeout: 5) && plus.isEnabled, kind)
            plus.tap()
            XCTAssertTrue(app.buttons[t("Restore")].waitForExistence(timeout: 10), kind)
            app.buttons[t("Close")].tap()
            goBack(app)
        }
    }

    /// Thailand counts years differently, and Germany uses 24 hours.
    func testOtherPlaces() {
        var app = start("-demo", "-plus", "-AppleLocale", "th_TH@calendar=buddhist")
        openRow("dates", app)
        XCTAssertTrue(app.descendants(matching: .any)[t("12 days to Registration")].firstMatch.waitForExistence(timeout: 10))
        snap("place-thailand")
        app.terminate()
        app = start("-demo", "-plus", "-AppleLocale", "de_DE")
        openRow("clock", app)
        XCTAssertTrue(app.buttons[t("Save")].waitForExistence(timeout: 10))
        snap("place-germany")
    }

    func testNoStore() {
        let app = start("-demo", "-nostore")
        openRow("service", app)
        tap(app.buttons[t("Add it with Plus")])
        XCTAssertTrue(app.buttons[t("Try again")].waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["buy"].exists)
        app.buttons[t("Restore")].tap()
        XCTAssertTrue(app.alerts.firstMatch.waitForExistence(timeout: 5))
        app.alerts.buttons[t("OK")].tap()
    }

    /// On iOS 27, Apple's page to cancel sometimes does not come and gives no error. Pressing again has to lead there anyway.
    func testCancelingWorksWhenApplesPageDoesNotCome() {
        let app = start("-demo", "-plus", "-noplanpage")
        tap(app.buttons[t("Settings")], timeout: 30)
        XCTAssertTrue(tap(app.buttons[t("Manage plan")]))
        sleep(4)
        XCTAssertEqual(app.state, .runningForeground, "The first press waits for Apple's page")
        app.buttons[t("Manage plan")].tap()
        // iPhone may put the app to sleep at once, so both ways of being in the background count. A slow Mac needs some time for Safari.
        for _ in 0..<40 where app.state == .runningForeground { sleep(1) }
        XCTAssertTrue(app.state == .runningBackground || app.state == .runningBackgroundSuspended, "The second press opens the page in the App Store, but the state is \(app.state.rawValue)")
        snap("plan-page-outside")
    }

    private func sayItWorkedInTheCar(_ app: XCUIApplication) {
        tap(app.buttons[t("Add to my car or phone")], timeout: 20)
        tap(app.buttons[t("In my car. Needs CarPlay and iOS 26 or later")])
        XCTAssertTrue(tap(app.buttons[t("It worked")]))
        XCTAssertTrue(app.buttons[t("Settings")].waitForExistence(timeout: 5))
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
        app.buttons[t("Close")].tap()
        XCTAssertTrue(app.buttons[t("Add to my car or phone")].waitForExistence(timeout: 5), "Closing leads back to their widgets")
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
        XCTAssertFalse(app.buttons[t("Restore")].waitForExistence(timeout: 6))
    }

    /// Apple's test store can hold on to a purchase for a moment. The next test starts only once the app is free again.
    private func takePlusBack(_ session: SKTestSession, _ app: XCUIApplication) {
        let locked = app.buttons.matching(NSPredicate(format: "identifier == 'row-service' AND label ENDSWITH %@", t("Plus"))).firstMatch
        for _ in 0..<5 {
            app.terminate()
            session.clearTransactions()
            sleep(2)
            app.launch()
            _ = app.buttons["row-service"].waitForExistence(timeout: 20)
            sleep(3)
            if locked.exists { return app.terminate() }
        }
        XCTFail("Plus stays on after the test purchase is taken back")
    }

    /// On iOS 27 a refused purchase still looks paid to the app.
    func testARefusedAskToBuyStaysFree() throws {
        let session = try SKTestSession(configurationFileNamed: "Plus")
        session.resetToDefaultState()
        session.clearTransactions()
        session.disableDialogs = true
        session.askToBuyEnabled = true
        let app = start("-demo")
        addTeardownBlock { self.takePlusBack(session, app) }
        XCTAssertTrue(tap(openPrices(app)), "Apple's test store shows no price")
        XCTAssertTrue(tap(app.alerts.buttons[t("OK")], timeout: 15), "The app says that it waits for approval")
        try session.declineAskToBuyTransaction(identifier: XCTUnwrap(session.allTransactions().first).identifier)
        sleep(5)
        XCTAssertTrue(app.buttons["buy"].exists, "The price page would close by itself if Plus were on")
        app.terminate()
        app.launch()
        XCTAssertTrue(app.buttons["row-service"].waitForExistence(timeout: 20))
        sleep(5)
        snap("refused")
        XCTAssertTrue(app.buttons["row-service"].label.hasSuffix(t("Plus")), "Plus is on although it was refused")
    }

    /// Buys the monthly plan, with whatever this test has told Apple's test store before.
    private func buyTheMonth(_ app: XCUIApplication) {
        let buy = openPrices(app)
        XCTAssertTrue(tap(app.buttons["monthly"], timeout: 10), "Apple's test store shows no price")
        buy.tap()
        XCTAssertTrue(app.buttons[t("Add Car card to my screen")].waitForExistence(timeout: 20), "Paying turns Plus on")
    }

    /// Is Plus on, as the main screen says?
    private func hasPlus(_ app: XCUIApplication) -> Bool {
        app.buttons["row-service"].waitForExistence(timeout: 20) && app.buttons["row-service"].label.hasSuffix(t("On"))
    }

    /// The month after a failed card. On iOS 27 it still looks paid to the app.
    private func failTheCard(extraDays: Bool) throws -> XCUIApplication {
        let session = try SKTestSession(configurationFileNamed: "Plus")
        session.resetToDefaultState()
        session.clearTransactions()
        session.disableDialogs = true
        session.billingGracePeriodIsEnabled = extraDays
        session.shouldEnterBillingRetryOnRenewal = true
        let app = start("-demo")
        addTeardownBlock { self.takePlusBack(session, app) }
        buyTheMonth(app)
        XCTAssertTrue(hasPlus(app))
        try session.forceRenewalOfSubscription(productIdentifier: "com.carglance.app.plus.monthly")
        sleep(5)
        app.terminate()
        app.launch()
        _ = app.buttons["row-service"].waitForExistence(timeout: 20)
        sleep(5)
        return app
    }

    func testAFailedCardWithoutExtraDaysTurnsPlusOff() throws {
        let app = try failTheCard(extraDays: false)
        snap("card-failed")
        XCTAssertFalse(hasPlus(app), "Plus stays on for a month that was not paid")
    }

    func testAFailedCardKeepsPlusDuringTheExtraDays() throws {
        let app = try failTheCard(extraDays: true)
        snap("card-failed-extra-days")
        XCTAssertTrue(hasPlus(app))
    }

    /// The plan runs out by itself, with a month that lasts 30 seconds. Then the person pays again.
    func testPayingAgainAfterPlusEnded() throws {
        let session = try SKTestSession(configurationFileNamed: "Plus")
        session.resetToDefaultState()
        session.clearTransactions()
        session.disableDialogs = true
        session.timeRate = .oneRenewalEveryThirtySeconds
        let app = start("-demo")
        addTeardownBlock { self.takePlusBack(session, app) }
        buyTheMonth(app)
        try session.disableAutoRenewForTransaction(identifier: XCTUnwrap(session.allTransactions().last).identifier)
        for _ in 0..<60 where hasPlus(app) { sleep(2) }
        XCTAssertFalse(hasPlus(app), "Plus ends while the app is open")
        XCTAssertFalse(app.staticTexts[t("Plus is on")].exists, "The title still says that Plus is on")
        snap("plan-ended")
        buyTheMonth(app)
        XCTAssertTrue(hasPlus(app), "Paid again, but Plus stays off")
        snap("plan-paid-again")
    }

    func testBuyingPlusFromTheCarCard() throws {
        let session = try SKTestSession(configurationFileNamed: "Plus")
        session.resetToDefaultState()
        session.clearTransactions()
        session.disableDialogs = true
        let app = start("-demo")
        addTeardownBlock { self.takePlusBack(session, app) }  // also when the test fails halfway
        let buy = openPrices(app)
        let isReady = buy.exists
        snap("13-plus-price")
        XCTAssertTrue(isReady)
        XCTAssertTrue(Words.bundle != nil || buy.label.contains("$19.99 a year"))
        XCTAssertTrue(app.staticTexts[t("Renews every year until you cancel.")].exists)
        XCTAssertTrue(Words.bundle != nil || app.buttons["yearly"].label.contains("$19.99"))
        let row = app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH '\(t("Dates to remember"))'")).firstMatch
        XCTAssertLessThan(row.frame.maxY, app.buttons["yearly"].frame.minY, "Three things Plus gives show above the prices, also on a small iPhone")
        app.buttons["monthly"].tap()
        XCTAssertTrue(Words.bundle != nil || app.buttons["monthly"].label.contains("$4.99"))
        XCTAssertTrue(Words.bundle != nil || buy.label.contains("$4.99 a month"))
        snap("13-plus-price-month")
        XCTAssertTrue(app.staticTexts[t("Renews every month until you cancel.")].exists)
        XCTAssertTrue(app.links[t("Terms")].exists || app.buttons[t("Terms")].exists)
        XCTAssertTrue(app.buttons[t("Restore")].exists && app.buttons[t("Privacy")].exists && app.buttons[t("Close")].exists)
        buy.tap()
        XCTAssertTrue(app.buttons[t("Add Car card to my screen")].waitForExistence(timeout: 20))
        snap("15-plus-is-on")
        app.buttons[t("Settings")].tap()
        XCTAssertTrue(app.buttons[t("Restore purchase")].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons[t("Get Plus")].exists)
        XCTAssertTrue(app.buttons[t("Manage plan")].exists)
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH '\(t("Renews "))'")).firstMatch.exists)
        snap("17-settings-plus")
    }
}
