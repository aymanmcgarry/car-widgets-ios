import XCTest

/// Puts the real widgets on the simulated Home Screen.
final class WidgetTests: XCTestCase {
    private let home = XCUIApplication(bundleIdentifier: "com.apple.springboard")

    /// The Home Screen as a customer sees it, for the store page and the website.
    func testHomeScreenForTheStore() {
        _ = start("-demo", "-plus").buttons["Add to my car or phone"].waitForExistence(timeout: 20)
        for page in 0..<2 {
            XCUIDevice.shared.press(.home)
            sleep(2)
            home.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.6)).press(forDuration: 2.5)
            XCTAssertTrue(tap(home.buttons["Edit"]) && tap(home.buttons["Add Widget"]))
            let search = home.searchFields.firstMatch
            if tap(search, timeout: 10) { search.typeText("Carglance") }
            sleep(2)
            home.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'Carglance'")).allElementsBoundByIndex.last(where: \.isHittable)?.tap()
            sleep(3)
            for _ in 0..<page { home.swipeLeft(); sleep(1) }
            home.buttons.matching(NSPredicate(format: "label CONTAINS 'Add Widget'")).allElementsBoundByIndex.last(where: \.isHittable)?.tap()
            sleep(4)
        }
        XCUIDevice.shared.press(.home)
        sleep(4)
        snap("store-home-screen")
    }

    func testHomeScreenWidgets() {
        continueAfterFailure = true
        let app = start("-demo", "-plus", "-frame")
        XCTAssertTrue(app.buttons["Add to my car or phone"].waitForExistence(timeout: 20))
        XCUIDevice.shared.press(.home)
        sleep(2)
        home.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.6)).press(forDuration: 2.5)
        XCTAssertTrue(tap(home.buttons["Edit"]), "Edit")
        XCTAssertTrue(tap(home.buttons["Add Widget"]), "Add Widget")
        let search = home.searchFields.firstMatch
        if tap(search, timeout: 10) { search.typeText("Carglance") }
        sleep(2)
        snap("w1-search")
        let ours = home.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'Carglance'"))
        if let hit = ours.allElementsBoundByIndex.last(where: \.isHittable) { hit.tap() }
        sleep(3)
        snap("w2-gallery-photo")
        for name in ["w2-gallery-clock", "w2-gallery-dates", "w2-gallery-name"] {
            home.swipeLeft()
            sleep(1)
            snap(name)
        }
        for _ in 0..<3 { home.swipeRight() }
        let add = home.buttons.matching(NSPredicate(format: "label CONTAINS 'Add Widget'"))
        if let button = add.allElementsBoundByIndex.last(where: \.isHittable) { button.tap() }
        sleep(4)
        XCUIDevice.shared.press(.home)
        sleep(4)
        snap("w3-home-screen")

        let widget = home.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'Photo of your car'")).firstMatch
        if widget.exists { widget.tap() } else { home.coordinate(withNormalizedOffset: CGVector(dx: 0.27, dy: 0.2)).tap() }
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 10), "Tapping the widget opens the app")
        sleep(2)
        snap("w4-opened-from-widget")
        XCUIDevice.shared.press(.home)
        sleep(2)

        // The Clear and Tinted looks people can choose for their whole Home Screen.
        for look in ["Clear", "Tinted"] {
            home.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.6)).press(forDuration: 2.5)
            guard tap(home.buttons["Edit"]), tap(home.buttons["Customize"]), tap(home.buttons[look]) else { return snap("w5-no-\(look)") }
            sleep(2)
            home.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.45)).tap()
            sleep(1)
            XCUIDevice.shared.press(.home)
            sleep(3)
            snap("w5-\(look)")
        }
    }
}
