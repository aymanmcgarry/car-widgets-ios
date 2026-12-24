import XCTest

/// Puts the real widgets on the simulated Home Screen, and tries the car.
final class WidgetTests: XCTestCase {
    private let home = XCUIApplication(bundleIdentifier: "com.apple.springboard")

    func test1HomeScreenWidgets() {
        continueAfterFailure = true
        let app = start("-demo", "-plus", "-frame")
        XCTAssertTrue(app.buttons["Add to my car or phone"].waitForExistence(timeout: 20))
        XCUIDevice.shared.press(.home)
        sleep(2)
        home.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.6)).press(forDuration: 2.5)
        XCTAssertTrue(tap(home.buttons["Edit"]), "Edit")
        XCTAssertTrue(tap(home.buttons["Add Widget"]), "Add Widget")
        let search = home.searchFields.firstMatch
        if tap(search, timeout: 10) { search.typeText("Dashpane") }
        sleep(2)
        snap("w1-search")
        let ours = home.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'Dashpane'"))
        if let hit = ours.allElementsBoundByIndex.last(where: \.isHittable) { hit.tap() }
        sleep(3)
        snap("w2-gallery-photo")
        tree("gallery", home)
        for name in ["w2-gallery-clock", "w2-gallery-countdown", "w2-gallery-name"] {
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
    }

    func test2CarSettings() {
        XCUIDevice.shared.system.open(URL(string: "prefs:root=General&path=CARPLAY")!)
        sleep(4)
        let settings = XCUIApplication(bundleIdentifier: "com.apple.Preferences")
        snap("c1-carplay-settings")
        tree("carplay", settings)
    }
}
