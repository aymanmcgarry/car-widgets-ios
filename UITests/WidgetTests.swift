import XCTest

/// Puts the real widgets on the simulated Home Screen.
final class WidgetTests: XCTestCase {
    private let home = XCUIApplication(bundleIdentifier: "com.apple.springboard")
    /// The names on iPhone's own buttons, in Arabic as on support.apple.com/ar-sa/118610.
    private let edit = Words.bundle == nil ? "Edit" : "تعديل", addWidget = Words.bundle == nil ? "Add Widget" : "إضافة أداة"

    func testHomeScreenWidgets() {
        continueAfterFailure = true
        let app = start("-demo", "-plus", "-frame")
        XCTAssertTrue(app.buttons[t("Add to my car or phone")].waitForExistence(timeout: 20))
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
        snap("w2-gallery-photo")
        for name in ["w2-gallery-clock", "w2-gallery-dates", "w2-gallery-name"] {
            Words.bundle == nil ? home.swipeLeft() : home.swipeRight()
            sleep(1)
            snap(name)
        }
        for _ in 0..<3 { Words.bundle == nil ? home.swipeRight() : home.swipeLeft() }
        let add = home.buttons.matching(NSPredicate(format: "label CONTAINS %@", addWidget))
        if let button = add.allElementsBoundByIndex.last(where: \.isHittable) { button.tap() }
        sleep(4)
        XCUIDevice.shared.press(.home)
        sleep(4)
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
