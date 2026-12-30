import XCTest

/// Puts the real widgets on the simulated Home Screen.
final class WidgetTests: XCTestCase {
    private let home = XCUIApplication(bundleIdentifier: "com.apple.springboard")
    /// The names on iPhone's own buttons, in Arabic as on support.apple.com/ar-sa/118610.
    private let edit = Words.bundle == nil ? "Edit" : "تعديل", addWidget = Words.bundle == nil ? "Add Widget" : "إضافة أداة"

    /// Apple's list of widgets, open at our first one.
    private func openGallery() {
        XCUIDevice.shared.press(.home)
        sleep(2)
        home.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.6)).press(forDuration: 2.5)
        XCTAssertTrue(tap(home.buttons[edit]), "Edit")
        XCTAssertTrue(tap(home.buttons[addWidget]), "Add Widget")
        let search = home.searchFields.firstMatch
        if tap(search, timeout: 10) { search.typeText("Carglance") }
        sleep(2)
        snap("w1-search")
        let ours = home.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'Carglance'"))
        if let hit = ours.allElementsBoundByIndex.last(where: \.isHittable) { hit.tap() }
        sleep(3)
    }

    private func addTheOneInFront() {
        let add = home.buttons.matching(NSPredicate(format: "label CONTAINS %@", addWidget))
        if let button = add.allElementsBoundByIndex.last(where: \.isHittable) { button.tap() }
        sleep(4)
        XCUIDevice.shared.press(.home)
        sleep(4)
    }

    /// The real widget on the Home Screen, with the app closed: one tap starts the drive, the next one stops it.
    func testTheDriveWidgetStartsWithOneTap() throws {
        if Words.bundle != nil { throw XCTSkip("The words do not change the button") }
        let app = start("-demo")
        XCTAssertTrue(app.buttons["Add to my car or phone"].waitForExistence(timeout: 20))
        app.terminate()
        openGallery()
        for _ in 0..<4 { home.swipeLeft(); sleep(1) }
        addTheOneInFront()
        func widget(_ words: String) -> XCUIElement {
            home.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", words)).firstMatch
        }
        snap("w6-drive-ready")
        XCTAssertTrue(tap(widget("Start drive"), timeout: 10), "No Drive widget on the Home Screen")
        XCTAssertTrue(widget("Driving for").waitForExistence(timeout: 15), "One tap starts it")
        snap("w6-drive-on")
        XCTAssertEqual(app.state, .notRunning, "Without opening the app")
        app.launchArguments = []
        app.launch()
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "identifier == 'row-drive' AND label CONTAINS 'Driving since'")).firstMatch.waitForExistence(timeout: 20), "The app knows")
        XCUIDevice.shared.press(.home)
        sleep(2)
        // iPhone returns to the page with the app's icon. The widget can be on the page before it.
        if !widget("Driving for").waitForExistence(timeout: 5) { home.swipeRight(); sleep(2) }
        XCTAssertTrue(tap(widget("Driving for"), timeout: 10), "The running drive is still on the widget")
        XCTAssertTrue(widget("Start drive").waitForExistence(timeout: 15), "The next tap stops it")
        app.activate()
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "identifier == 'row-drive' AND label CONTAINS 'Says when to take a break'")).firstMatch.waitForExistence(timeout: 20), "An open app hears of it too")
    }

    func testHomeScreenWidgets() {
        continueAfterFailure = true
        let app = start("-demo", "-plus", "-frame", "-weather", "snow")
        XCTAssertTrue(app.buttons[t("Add to my car or phone")].waitForExistence(timeout: 20))
        openGallery()
        snap("w2-gallery-photo")
        let others = ["clock", "dates", "weather", "drive", "parking", "service"]
        for name in others {
            Words.bundle == nil ? home.swipeLeft() : home.swipeRight()
            sleep(1)
            snap("w2-gallery-\(name)")
        }
        for _ in others { Words.bundle == nil ? home.swipeRight() : home.swipeLeft() }
        addTheOneInFront()
        snap("w3-home-screen")

        let widget = home.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", t("Photo of your car"))).firstMatch
        if widget.exists { widget.tap() } else { home.coordinate(withNormalizedOffset: CGVector(dx: 0.27, dy: 0.2)).tap() }
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 10), "Tapping the widget opens the app")
        sleep(2)
        snap("w4-opened-from-widget")
        XCUIDevice.shared.press(.home)
        sleep(2)

        // The Clear and Tinted looks people can choose for their whole Home Screen. The words do not change them.
        if Words.bundle != nil { return }
        for look in ["Clear", "Tinted"] {
            home.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.6)).press(forDuration: 2.5)
            guard tap(home.buttons[edit]), tap(home.buttons["Customize"]), tap(home.buttons[look]) else { return snap("w5-no-\(look)") }
            sleep(2)
            home.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.45)).tap()
            sleep(1)
            XCUIDevice.shared.press(.home)
            sleep(2)
            // Our widgets are on the second page.
            home.swipeLeft()
            sleep(3)
            XCTAssertTrue(home.icons["Carglance"].firstMatch.isHittable, "The page with our widgets")
            snap("w5-\(look)")
            home.swipeRight()
            sleep(1)
        }
    }
}
