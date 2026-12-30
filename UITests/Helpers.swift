import XCTest

/// The app's own translations, when the simulator is set to another language: `scripts/simulator.sh arabic`.
enum Words {
    private static let settings = ProcessInfo.processInfo.environment
    static let place = Locale(identifier: settings["PLACE"] ?? "en_US")
    static let bundle = settings["LANGUAGE"].flatMap { Bundle(for: TourTests.self).path(forResource: $0, ofType: "lproj") }.flatMap(Bundle.init(path:))

    static func find(_ english: String) -> String? {
        let found = bundle?.localizedString(forKey: english, value: "?", table: nil)
        return found == "?" ? nil : found
    }
}

/// What the app shows for an English text, in the language of the simulator.
func t(_ english: String) -> String {
    guard Words.bundle != nil else { return english }
    if let found = Words.find(english) { return found }
    let parts = english.components(separatedBy: " ")
    if parts.count > 2, let number = Int(parts[0]), parts[1] == "days" {  // a widget: 12 days to Registration
        let key = "days \(parts[2])", rest = parts.dropFirst(3).joined(separator: " ")
        let form = number == 2 ? "two" : (3...10).contains(number % 100) ? "few" : (11...99).contains(number % 100) ? "many" : "other"
        let shown = number.formatted(.number.grouping(.never).locale(Words.place))
        return [shown, Words.find("\(key)|\(form)") ?? t(key), rest.isEmpty ? "" : t(rest)].filter { !$0.isEmpty }.joined(separator: " ")
    }
    if let number = parts.compactMap({ Int($0) }).first, let found = Words.find(english.replacingOccurrences(of: "\(number)", with: "%lld")) {
        return String(format: found, locale: Words.place, number)
    }
    if english.contains(". ") { return english.components(separatedBy: ". ").map(t).joined(separator: ". ") }
    for shape in ["Add %@ to my screen", "Renews %@", "Try %@", "%@, part of Plus", "%@, done", "%@ clock", "%@ style"] {
        let ends = shape.components(separatedBy: "%@")
        if english.hasPrefix(ends[0]), english.hasSuffix(ends[1]), let found = Words.find(shape) {
            let middle = String(english.dropFirst(ends[0].count).dropLast(ends[1].count))
            // From right to left, the system puts invisible marks around a text that goes into another one.
            return String(format: found, middle.isEmpty ? "" : "\u{2068}\(t(middle))\u{2069}")
        }
    }
    XCTFail("Not translated: \(english)")
    return english
}

extension XCTestCase {
    /// Where the solid strip behind the buttons at the bottom starts: 10 points above the first of them. One point for rounding.
    private func edge(of footer: XCUIElement) -> CGFloat { footer.frame.minY - 10 + 1 }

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
        // The photo stays on top while the scenes scroll away under it.
        let photo = app.descendants(matching: .any)[t("Your photo in the widget")].firstMatch
        if photo.exists {
            for _ in 0..<6 where element.exists && element.frame.minY < photo.frame.maxY + 40 {
                let finger = window.coordinate(withNormalizedOffset: .zero)
                    .withOffset(CGVector(dx: window.frame.width / 2, dy: photo.frame.maxY - window.frame.minY + 70))
                finger.press(forDuration: 0.05, thenDragTo: finger.withOffset(CGVector(dx: 0, dy: 90)))
            }
        }
        for _ in 0..<14 where element.exists && (element.frame.maxX > window.frame.maxX || element.frame.minX < window.frame.minX) {
            let height = element.frame.midY - window.frame.minY, isRight = element.frame.maxX > window.frame.maxX
            let finger = window.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: window.frame.width / 2, dy: height))
            finger.press(forDuration: 0.05, thenDragTo: finger.withOffset(CGVector(dx: isRight ? -130 : 130, dy: 0)))
        }
    }

    /// Scrolls until the element is clear of the buttons that stay at the bottom, as a person would. The finger starts on `from`.
    func reveal(_ element: XCUIElement, above footer: XCUIElement, from: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        for _ in 0..<14 where element.exists && element.frame.maxY > edge(of: footer) {
            let finger = from.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            finger.press(forDuration: 0.05, thenDragTo: finger.withOffset(CGVector(dx: 0, dy: -160)))
        }
        XCTAssertLessThanOrEqual(element.frame.maxY, edge(of: footer), "Still under the buttons at the bottom: \(element.label)", file: file, line: line)
    }

    /// Opens a widget's page from the main screen. The list is longer than the screen, so the row may first have to come into view.
    @discardableResult
    func openRow(_ kind: String, _ app: XCUIApplication, timeout: TimeInterval = 20) -> Bool {
        let row = app.buttons["row-\(kind)"], window = app.windows.firstMatch
        guard row.waitForExistence(timeout: timeout) else { return false }
        // Clear of the clock at the top and of the button that stays at the bottom.
        let top = window.frame.minY + 70, bottom = window.frame.maxY - 125
        for _ in 0..<14 where row.frame.minY < top || row.frame.maxY > bottom {
            let finger = window.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            finger.press(forDuration: 0.05, thenDragTo: finger.withOffset(CGVector(dx: 0, dy: row.frame.minY < top ? 160 : -160)))
        }
        row.tap()
        return true
    }

    /// Scrolls to the end of a page. The last thing on it has to come clear of the buttons that stay at the bottom.
    func checkEnd(of screen: String, _ app: XCUIApplication, last: XCUIElement, above footer: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(last.waitForExistence(timeout: 10), "\(screen): the last thing on the page is not there", file: file, line: line)
        XCTAssertTrue(footer.exists, "\(screen): no buttons at the bottom", file: file, line: line)
        let window = app.windows.firstMatch
        for _ in 0..<12 where last.frame.maxY > edge(of: footer) {
            let finger = window.coordinate(withNormalizedOffset: .zero)
                .withOffset(CGVector(dx: window.frame.width / 2, dy: footer.frame.minY - window.frame.minY - 30))
            finger.press(forDuration: 0.05, thenDragTo: finger.withOffset(CGVector(dx: 0, dy: -220)))
            sleep(1)  // the page comes to rest
        }
        let end = last.frame, top = edge(of: footer)
        if end.maxY > top { snap("covered-\(screen)") }
        XCTAssertLessThanOrEqual(end.maxY, top, "\(screen): the end of the page stays under the buttons", file: file, line: line)
    }

    /// The end of every page that has buttons at the bottom. A screen that is not named here fails, so a new one is not forgotten.
    func checkEnd(of screen: String, _ app: XCUIApplication) {
        func text(_ words: String) -> XCUIElement { app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", t(words))).firstMatch }
        let color = text("One color for all your widgets. Plus gives each its own.")
        switch screen {
        case "06-clock-dial", "18-news-clock": checkEnd(of: screen, app, last: color, above: text("This style is part of Plus. Ring is free."))
        case "12-dates": checkEnd(of: screen, app, last: color, above: text("Plus keeps up to 20 dates and shows the next one."))
        case "12-date": checkEnd(of: screen, app, last: app.buttons[t("Delete this date")], above: app.buttons[t("Mark as done")])
        case "20-drive": checkEnd(of: screen, app, last: color, above: app.buttons[t("Start drive")])
        case "21-parking": checkEnd(of: screen, app, last: color, above: app.buttons[t("Save")])
        case "22-service": checkEnd(of: screen, app, last: app.buttons[t("White")], above: text("Try it as long as you like. Plus lets you add it to your car or phone."))
        case "12-photo-words": checkEnd(of: screen, app, last: text("Show the date"), above: app.buttons[t("Save")])
        case "24-weather": checkEnd(of: screen, app, last: text("Where this weather comes from"), above: text("Try it as long as you like. Plus lets you add it to your car or phone."))
        case "13-plus-more": checkEnd(of: screen, app, last: app.descendants(matching: .any)["newest"].firstMatch, above: text("The App Store could not be reached."))
        case "03-photo":
            let more = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", t("Add up to 20 photos"))).firstMatch
            checkEnd(of: screen, app, last: more, above: app.buttons[t("Change photo")])
        case "18-news-scene": checkEnd(of: screen, app, last: app.buttons[t("White")], above: text("This scene is part of Plus. The ones without a lock are free."))
        case "08-car-guide": checkEnd(of: screen, app, last: text("Find this app and pick your widget."), above: app.buttons[t("It worked")])
        case "16-not-showing": checkEnd(of: screen, app, last: text("Unplug the phone, wait ten seconds and connect again."), above: app.buttons[t("Done")])
        case "10-phone-guide": checkEnd(of: screen, app, last: text("Drag it where you like."), above: app.buttons[t("Done")])
        case "04-home", "06-clock", "13-plus": break  // home comes last in the tour, the other two are the pages of the next step
        case "13-plus-privacy", "18-news", "07-place", "17-settings", "17-privacy": break  // nothing stays at the bottom
        default: XCTFail("\(screen): say here what is last on this page and what stays at the bottom")
        }
    }

    /// A page on top of another one has the same button. This taps the one that can be reached.
    func goBack(_ app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line) {
        let backs = app.buttons.matching(NSPredicate(format: "label == '\(t("Back"))'"))
        XCTAssertTrue(backs.firstMatch.waitForExistence(timeout: 6), "No way back", file: file, line: line)
        (backs.allElementsBoundByIndex.last { $0.isHittable } ?? backs.firstMatch).tap()
    }

    /// From the main screen to the price page. On a short screen the row starts under the button at the bottom,
    /// and Apple's test store sometimes needs a second try.
    func openPrices(_ app: XCUIApplication) -> XCUIElement {
        let buy = app.buttons["buy"]
        XCTAssertTrue(openRow("service", app, timeout: 30))
        XCTAssertTrue(tap(app.buttons[t("Add it with Plus")], timeout: 10), "No way to the price page")
        for _ in 0..<4 where !buy.waitForExistence(timeout: 10) { tap(app.buttons[t("Try again")], timeout: 1) }
        return buy
    }

    /// Goes to every screen a person can reach with a photo added, and hands each one over.
    func visitEveryScreen(_ app: XCUIApplication, look: (String) throws -> Void) throws {
        func open(_ button: XCUIElement, _ screen: String, shows element: XCUIElement) throws {
            let isRow = button.waitForExistence(timeout: 20) && button.identifier.hasPrefix("row-")
            XCTAssertTrue(isRow ? openRow(String(button.identifier.dropFirst(4)), app) : tap(button, timeout: 20), "No way to \(screen)")
            XCTAssertTrue(element.waitForExistence(timeout: 10), screen)
            try look(screen)
        }
        let car = app.buttons[t("In my car. Needs CarPlay and iOS 26 or later")]
        XCTAssertTrue(app.buttons[t("Add to my car or phone")].waitForExistence(timeout: 30))
        try look("04-home")
        try open(app.buttons["row-clock"], "06-clock", shows: app.buttons[t("Save")])
        try open(app.buttons[t("Dial, part of Plus")], "06-clock-dial", shows: app.buttons[t("Use it with Plus")])
        goBack(app)
        try open(app.buttons["row-dates"], "12-dates", shows: app.buttons[t("Add more with Plus")])
        try open(app.buttons.matching(NSPredicate(format: "label BEGINSWITH '\(t("Registration"))'")).firstMatch, "12-date", shows: app.buttons[t("Save")])
        XCTAssertTrue(app.buttons[t("Mark as done")].exists, "Next to Save, the button says what it does")
        goBack(app)
        goBack(app)
        try open(app.buttons["row-drive"], "20-drive", shows: app.buttons[t("Start drive")])
        goBack(app)
        try open(app.buttons["row-parking"], "21-parking", shows: app.buttons[t("Save")])
        goBack(app)
        try open(app.buttons["row-weather"], "24-weather", shows: app.buttons[t("Show my weather")])
        goBack(app)
        try open(app.buttons["row-service"], "22-service", shows: app.textFields[t("At what mileage?")])
        try open(app.buttons[t("Add it with Plus")], "13-plus", shows: app.buttons[t("Restore")])
        app.swipeUp()
        sleep(1)
        try look("13-plus-more")
        try open(app.buttons[t("Privacy")], "13-plus-privacy", shows: app.staticTexts[t("We collect nothing")])
        goBack(app)
        tap(app.buttons[t("Close")])
        XCTAssertTrue(app.buttons[t("Add it with Plus")].waitForExistence(timeout: 5), "Closing Plus returns to the car card")
        goBack(app)
        snap("04-home-lower")
        try open(app.buttons["row-photo"], "03-photo", shows: app.buttons[t("Change photo")])
        try open(app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", t("Time, date and name"))).firstMatch, "12-photo-words", shows: app.textFields[t("Your car’s name")])
        goBack(app)
        goBack(app)
        try open(app.buttons["row-news"], "18-news", shows: app.staticTexts[t("New every month")])
        try open(app.buttons[t("Try Flip clock")], "18-news-clock", shows: app.buttons[t("Use it with Plus")])
        goBack(app)
        try open(app.buttons[t("Try City rain")], "18-news-scene", shows: app.buttons[t("Use it with Plus")])
        goBack(app)
        goBack(app)
        try open(app.buttons[t("Add to my car or phone")], "07-place", shows: car)
        try open(car, "08-car-guide", shows: app.buttons[t("It worked")])
        try open(app.buttons[t("I don’t see it")], "16-not-showing", shows: app.staticTexts[t("Not showing up?")])
        goBack(app)
        goBack(app)
        try open(app.buttons[t("On my phone. Shows on your Home Screen")], "10-phone-guide", shows: app.staticTexts[t("Put it on your phone")])
        tap(app.buttons[t("Done")])
        try open(app.buttons[t("Settings")], "17-settings", shows: app.buttons[t("Restore purchase")])
        XCTAssertTrue(app.buttons[t("Send feedback")].exists && app.buttons[t("Save my picture")].exists && app.buttons[t("Save what I typed")].exists && app.buttons[t("Delete everything I made")].exists)
        try open(app.buttons[t("Privacy")], "17-privacy", shows: app.staticTexts[t("We collect nothing")])
        goBack(app)
        goBack(app)
        XCTAssertTrue(app.buttons[t("Add to my car or phone")].waitForExistence(timeout: 5), "Back leads home")
    }
}
