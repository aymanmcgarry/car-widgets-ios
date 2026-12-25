import XCTest

extension XCTestCase {
    func snap(_ name: String) {
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot(), quality: .medium)
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    func start(_ arguments: String...) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = arguments
        app.launch()
        return app
    }

    @discardableResult
    func tap(_ element: XCUIElement, timeout: TimeInterval = 6) -> Bool {
        guard element.waitForExistence(timeout: timeout) else { return false }
        element.tap()
        return true
    }

    /// Scrolls a row of buttons sideways until this one is on the screen. On an iPad the app is a window in the middle of the screen.
    func bringIn(_ element: XCUIElement, _ app: XCUIApplication) {
        let window = app.windows.firstMatch
        for _ in 0..<6 where element.exists && (element.frame.maxX > window.frame.maxX || element.frame.minX < window.frame.minX) {
            let height = element.frame.midY - window.frame.minY, isRight = element.frame.maxX > window.frame.maxX
            let finger = window.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: window.frame.width / 2, dy: height))
            finger.press(forDuration: 0.05, thenDragTo: finger.withOffset(CGVector(dx: isRight ? -130 : 130, dy: 0)))
        }
    }

    /// Scrolls until the element is clear of the buttons that stay at the bottom, as a person would. The finger starts on `from`.
    func reveal(_ element: XCUIElement, above footer: XCUIElement, from: XCUIElement) {
        for _ in 0..<5 where element.exists && element.frame.maxY > footer.frame.minY - 10 {
            let finger = from.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            finger.press(forDuration: 0.05, thenDragTo: finger.withOffset(CGVector(dx: 0, dy: -160)))
        }
    }

    /// A page on top of another one has the same button. This taps the one that can be reached.
    func goBack(_ app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line) {
        let backs = app.buttons.matching(NSPredicate(format: "label == 'Back'"))
        XCTAssertTrue(backs.firstMatch.waitForExistence(timeout: 6), "No way back", file: file, line: line)
        (backs.allElementsBoundByIndex.last { $0.isHittable } ?? backs.firstMatch).tap()
    }

    /// Goes to every screen a person can reach with a photo added, and hands each one over.
    func visitEveryScreen(_ app: XCUIApplication, look: (String) throws -> Void) throws {
        func open(_ button: XCUIElement, _ screen: String, shows element: XCUIElement) throws {
            // With large letters the lower rows start under the button that stays at the bottom.
            let footer = app.buttons["Add to my car or phone"]
            if button.waitForExistence(timeout: 20), button.identifier.hasPrefix("row-"), footer.exists { reveal(button, above: footer, from: app) }
            XCTAssertTrue(tap(button, timeout: 20), "No way to \(screen)")
            XCTAssertTrue(element.waitForExistence(timeout: 10), screen)
            try look(screen)
        }
        let car = app.buttons["In my car. Needs CarPlay and iOS 26 or later"]
        XCTAssertTrue(app.buttons["Add to my car or phone"].waitForExistence(timeout: 30))
        try look("04-home")
        try open(app.buttons["row-clock"], "06-clock", shows: app.buttons["Save"])
        try open(app.buttons["Dial, part of Plus"], "06-clock-dial", shows: app.buttons["Use it with Plus"])
        goBack(app)
        try open(app.buttons["row-dates"], "12-dates", shows: app.buttons["Add more with Plus"])
        try open(app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Registration'")).firstMatch, "12-date", shows: app.buttons["Save"])
        XCTAssertTrue(app.buttons["Mark as done"].exists, "Next to Save, the button says what it does")
        goBack(app)
        goBack(app)
        try open(app.buttons["row-name"], "12-name", shows: app.buttons["Add it with Plus"])
        try open(app.buttons["Add it with Plus"], "13-plus", shows: app.buttons["Restore"])
        app.swipeUp()
        sleep(1)
        try look("13-plus-more")
        try open(app.buttons["Privacy"], "13-plus-privacy", shows: app.staticTexts["We collect nothing"])
        goBack(app)
        tap(app.buttons["Close"])
        XCTAssertTrue(app.buttons["Add it with Plus"].waitForExistence(timeout: 5), "Closing Plus returns to the name")
        goBack(app)
        try open(app.buttons["row-photo"], "03-photo", shows: app.buttons["Change photo"])
        goBack(app)
        reveal(app.buttons["row-news"], above: app.buttons["Add to my car or phone"], from: app.buttons["row-dates"])
        try open(app.buttons["row-news"], "18-news", shows: app.staticTexts["New every month"])
        try open(app.buttons["Try Flip clock"], "18-news-clock", shows: app.buttons["Use it with Plus"])
        goBack(app)
        try open(app.buttons["Try City rain"], "18-news-scene", shows: app.buttons["Use it with Plus"])
        goBack(app)
        goBack(app)
        try open(app.buttons["Add to my car or phone"], "07-place", shows: car)
        try open(car, "08-car-guide", shows: app.buttons["It worked"])
        try open(app.buttons["I don’t see it"], "16-not-showing", shows: app.staticTexts["Not showing up?"])
        goBack(app)
        goBack(app)
        try open(app.buttons["On my phone. Shows on your Home Screen"], "10-phone-guide", shows: app.staticTexts["Put it on your phone"])
        tap(app.buttons["Done"])
        try open(app.buttons["Settings"], "17-settings", shows: app.buttons["Restore purchase"])
        XCTAssertTrue(app.buttons["Send feedback"].exists && app.buttons["Save my picture"].exists && app.buttons["Save my dates and car name"].exists && app.buttons["Delete everything I made"].exists)
        try open(app.buttons["Privacy"], "17-privacy", shows: app.staticTexts["We collect nothing"])
        goBack(app)
        goBack(app)
        XCTAssertTrue(app.buttons["Add to my car or phone"].waitForExistence(timeout: 5), "Back leads home")
    }
}
