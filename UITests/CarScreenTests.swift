import XCTest

/// Adds the Photo widget to the simulated car screen through the Settings app.
final class CarScreenTests: XCTestCase {
    private let settings = XCUIApplication(bundleIdentifier: "com.apple.Preferences")

    private func snap(_ name: String, _ app: XCUIApplication) {
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
        print("TREE \(name)\n\(app.debugDescription)\nEND TREE")
    }

    /// Taps the first element with this text, scrolling down to find it.
    @discardableResult
    private func tap(_ text: String, in app: XCUIApplication) -> Bool {
        let match = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label CONTAINS[c] %@", text)).firstMatch
        for _ in 0..<6 {
            if match.waitForExistence(timeout: 2), match.isHittable { match.tap(); sleep(2); return true }
            app.swipeUp()
        }
        return false
    }

    func testAddPhotoWidget() {
        continueAfterFailure = true
        let app = XCUIApplication()
        app.launchArguments = ["-demo"]
        app.launch()
        XCTAssertTrue(app.images["photo"].waitForExistence(timeout: 20))
        snap("1-app", app)

        settings.launch()
        XCTAssertTrue(tap("General", in: settings), "General")
        XCTAssertTrue(tap("CarPlay", in: settings), "CarPlay")
        snap("2-carplay", settings)
        let car = settings.cells.firstMatch
        if car.waitForExistence(timeout: 5) { car.tap(); sleep(2) }
        snap("3-car", settings)
        XCTAssertTrue(tap("Widgets", in: settings), "Widgets")
        snap("4-widgets", settings)
        XCTAssertTrue(tap("Add Widget", in: settings), "Add Widgets")
        sleep(3)
        snap("5-gallery", settings)
        XCTAssertTrue(tap("Dashpane", in: settings), "Dashpane")
        snap("6-dashpane", settings)
        tap("Add Widget", in: settings)
        sleep(3)
        snap("7-added", settings)
    }
}
