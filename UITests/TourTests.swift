import StoreKitTest
import XCTest

/// Walks through the app the way a person would.
final class TourTests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    func testNewPersonLooksAroundThenPicksAPhoto() {
        let app = start("-fresh")
        XCTAssertTrue(app.buttons["Choose a photo"].waitForExistence(timeout: 20))
        snap("01-first-open")
        app.buttons["Look around first"].tap()
        XCTAssertTrue(app.buttons["Use the clock"].waitForExistence(timeout: 5))
        snap("05-no-photo")
        app.buttons["Add photo"].tap()
        let photo = app.images.matching(NSPredicate(format: "identifier CONTAINS 'PXGGridLayout' OR label BEGINSWITH 'Photo'")).firstMatch
        XCTAssertTrue(photo.waitForExistence(timeout: 20))
        sleep(2)
        snap("02-picker")
        photo.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        XCTAssertTrue(app.buttons["Looks good"].waitForExistence(timeout: 30))
        sleep(1)
        snap("03-fit")
        app.buttons["Looks good"].tap()
        XCTAssertTrue(app.buttons["Add to my car or phone"].waitForExistence(timeout: 15))
        snap("04-home-own-photo")
    }

    func testScreensWithAPhoto() {
        let app = start("-demo")
        XCTAssertTrue(app.buttons["Add to my car or phone"].waitForExistence(timeout: 20))
        snap("04-home")
        app.buttons["row-clock"].tap()
        XCTAssertTrue(app.buttons["Save"].waitForExistence(timeout: 5))
        snap("06-clock")
        app.buttons["Dial, part of Plus"].tap()
        XCTAssertTrue(app.buttons["Use it with Plus"].waitForExistence(timeout: 5))
        snap("06-clock-dial")
        app.buttons["Digits, part of Plus"].tap()
        snap("06-clock-digits")
        app.buttons["Back"].tap()
        tap(app.buttons["row-countdown"])
        XCTAssertTrue(app.buttons["Add it with Plus"].waitForExistence(timeout: 5))
        snap("12-countdown")
        app.buttons["Back"].tap()
        tap(app.buttons["row-name"])
        XCTAssertTrue(app.buttons["Add it with Plus"].waitForExistence(timeout: 5))
        snap("12-name")
        app.buttons["Back"].tap()
        tap(app.buttons["row-photo"])
        XCTAssertTrue(app.buttons["Change photo"].waitForExistence(timeout: 5))
        snap("03-photo")
        app.buttons["Back"].tap()
        tap(app.buttons["Add to my car or phone"])
        let car = app.buttons["In my car. Needs CarPlay and iOS 26 or later"]
        XCTAssertTrue(car.waitForExistence(timeout: 5))
        snap("07-place")
        car.tap()
        XCTAssertTrue(app.buttons["I don’t see it"].waitForExistence(timeout: 5))
        snap("08-car-guide")
        app.buttons["I don’t see it"].tap()
        XCTAssertTrue(app.staticTexts["Not showing up?"].waitForExistence(timeout: 5))
        snap("16-not-showing")
        app.buttons["Back"].tap()
        app.buttons["Back"].tap()
        tap(app.buttons["On my phone. Shows on your Home Screen"])
        XCTAssertTrue(app.staticTexts["Put it on your phone"].waitForExistence(timeout: 5))
        snap("10-phone-guide")
        app.buttons["Done"].tap()
        tap(app.buttons["Settings"])
        XCTAssertTrue(app.buttons["Restore purchase"].waitForExistence(timeout: 5))
        snap("17-settings")
    }

    func testFittingACarThatWasCutOut() {
        let app = start("-demo", "-fit")
        let scene = app.switches.firstMatch
        XCTAssertTrue(scene.waitForExistence(timeout: 20))
        snap("03-fit-night")
        let picture = app.descendants(matching: .any)["Your photo in the widget"].firstMatch
        picture.swipeLeft()
        app.buttons["Violet"].tap()
        snap("03-fit-moved")
        app.buttons["Looks good"].tap()
        XCTAssertTrue(app.buttons["Add to my car or phone"].waitForExistence(timeout: 15))
        snap("03-fit-saved")
    }

    func testVeryLargeText() {
        let app = start("-demo", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL")
        XCTAssertTrue(app.buttons["Add to my car or phone"].waitForExistence(timeout: 20))
        snap("z-large-home")
        app.buttons["row-countdown"].tap()
        XCTAssertTrue(app.buttons["Add it with Plus"].waitForExistence(timeout: 5))
        snap("z-large-countdown")
        app.buttons["Add it with Plus"].tap()
        sleep(3)
        snap("z-large-plus")
    }

    func testBuyingPlusFromTheCountdown() throws {
        let session = try SKTestSession(configurationFileNamed: "Plus")
        session.resetToDefaultState()
        session.clearTransactions()
        session.disableDialogs = true
        defer { session.clearTransactions() }
        let app = start("-demo")
        tap(app.buttons["row-countdown"], timeout: 20)
        tap(app.buttons["Add it with Plus"])
        let buy = app.buttons["buy"]
        let isReady = buy.waitForExistence(timeout: 15)
        snap("13-plus")
        XCTAssertTrue(isReady)
        buy.tap()
        XCTAssertTrue(app.buttons["Add Countdown to my screen"].waitForExistence(timeout: 20))
        snap("15-plus-is-on")
        app.buttons["Settings"].tap()
        XCTAssertTrue(app.buttons["Restore purchase"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Get Plus"].exists)
        snap("17-settings-plus")
    }
}
