import XCTest

/// Not checks: these make the real screens for the App Store pictures and the website. `scripts/simulator.sh` runs them by themselves.
final class StoreTests: XCTestCase {
    private let home = XCUIApplication(bundleIdentifier: "com.apple.springboard")
    /// The folder `design/store-car` on the Mac.
    private let car = ProcessInfo.processInfo.environment["STORE_CAR"] ?? ""

    func testScreensForEachCountry() {
        let countries = [("us", "en_US", "Registration|12;Oil change|48;Insurance|96"), ("uk", "en_GB", "MOT|12;Service|48;Insurance|96"),
                         ("au", "en_AU", "Rego|12;Service|48;Insurance|96"), ("ca", "en_CA", "Winter tires|12;Oil change|48;Insurance|96")]
        for (name, locale, dates) in countries {
            let place = ["-AppleLanguages", "(\(locale.replacingOccurrences(of: "_", with: "-")))", "-AppleLocale", locale]
            let app = XCUIApplication()
            app.launchArguments = ["-demo", "-plus", "-car", car, "-dates", dates, "-time", "-weather", "rain"] + place
            app.launch()
            XCTAssertTrue(app.buttons["row-dates"].waitForExistence(timeout: 30))
            sleep(1)
            snap("store-\(name)-home")
            app.buttons["row-dates"].tap()
            XCTAssertTrue(app.buttons["Add a date"].waitForExistence(timeout: 10))
            sleep(1)
            snap("store-\(name)-dates")
            app.terminate()
            app.launchArguments = ["-demo", "-plus", "-car", car, "-fit", "-time"] + place
            app.launch()
            XCTAssertTrue(app.buttons["Looks good"].waitForExistence(timeout: 30))
            for place in ["Ocean drive", "City lights", "Track day", "Snow forest"] {
                bringIn(app.buttons[place], app)
                tap(app.buttons[place])
                sleep(1)
                snap("store-\(name)-place-\(place.lowercased().replacingOccurrences(of: " ", with: "-"))")
            }
            bringIn(app.buttons["Live sky"], app)
            tap(app.buttons["Live sky"])
            for time in ["Day", "Sunset"] {
                tap(app.buttons[time])
                sleep(1)
                snap("store-\(name)-fit-\(time.lowercased())")
            }
            app.terminate()
        }
    }

    /// The Home Screen as a customer sees it, for the store page and the website.
    func testHomeScreenForTheStore() {
        _ = start("-demo", "-plus", "-car", car).buttons["Add to my car or phone"].waitForExistence(timeout: 20)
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
}
