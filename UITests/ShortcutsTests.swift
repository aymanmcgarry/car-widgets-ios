import XCTest

/// The Drive page tells people which buttons to tap in Apple's Shortcuts app. Apple changes them now and then,
/// so this walks through that app and keeps a picture and the names of the buttons at each step.
final class ShortcutsTests: XCTestCase {
    private let shortcuts = XCUIApplication(bundleIdentifier: "com.apple.shortcuts")

    private func look(_ name: String) {
        sleep(2)
        snap("shortcuts-\(name)")
        let words = XCTAttachment(string: shortcuts.debugDescription)
        words.name = "shortcuts-\(name)-words"
        words.lifetime = .keepAlways
        add(words)
        print("SHORTCUTS \(name)\n\(shortcuts.debugDescription)")
    }

    /// Taps the first of these that is on the screen.
    @discardableResult
    private func tapAny(_ names: String..., timeout: TimeInterval = 4) -> Bool {
        for name in names {
            let found = shortcuts.descendants(matching: .any).matching(NSPredicate(format: "label ==[c] %@ OR label BEGINSWITH[c] %@ OR label ENDSWITH[c] %@", name, name + ",", ", " + name)).allElementsBoundByIndex
            if let button = found.last(where: \.isHittable) { button.tap(); return true }
        }
        guard timeout > 0 else { return false }
        sleep(2)
        for name in names where shortcuts.buttons[name].firstMatch.exists { shortcuts.buttons[name].firstMatch.tap(); return true }
        return false
    }

    func testTheStepsForAnAutomation() throws {
        if Words.bundle != nil { throw XCTSkip("Apple's app is in English here") }
        continueAfterFailure = true
        // The app has to have been open once before Shortcuts knows its actions.
        XCTAssertTrue(start("-demo").buttons["Add to my car or phone"].waitForExistence(timeout: 30))
        sleep(5)
        shortcuts.launch()
        XCTAssertTrue(shortcuts.wait(for: .runningForeground, timeout: 30))
        for _ in 0..<3 { tapAny("Continue", "Get Started", "Not Now", timeout: 0); sleep(2) }
        look("1-open")
        XCTAssertTrue(shortcuts.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'Carglance'")).firstMatch.exists, "The app has no place in the list of shortcuts")
        // A simulated iPhone has never met a car, so Apple leaves CarPlay out. Airplane Mode is set up the same way.
        if #available(iOS 27, *) {
            XCTAssertTrue(tapAny("Create Shortcut", "New Shortcut"), "No plus")
            look("2-new")
            XCTAssertTrue(tapAny("Automation"), "No Automation")
            look("3-triggers")
            pickAirplaneMode()
            look("4-chosen")
            // The arrow behind "On" opens the options. Its own frame lies off the screen, so it is tapped by its place.
            let state = shortcuts.buttons["State"].firstMatch
            if state.exists { state.coordinate(withNormalizedOffset: CGVector(dx: 1, dy: 0.5)).withOffset(CGVector(dx: 20, dy: 0)).tap() }
            look("4-more")
            findStartDrive()
            tapAny("Cancel", timeout: 0)
            XCTAssertTrue(tapAny("info"), "No info button")
            look("5-info")
            XCTAssertTrue(tapAny("Privacy"), "No Privacy")
            look("6-privacy")
            // It is on from the start. If Apple changes that, the Drive page needs a step for it: the iPhone is locked in the car.
            XCTAssertEqual(shortcuts.switches["Allow Running When Locked"].firstMatch.value as? String, "1")
        } else {
            XCTAssertTrue(tapAny("Automation"), "No Automation")
            look("2-automation")
            XCTAssertTrue(tapAny("New Automation"), "No New Automation")
            look("3-triggers")
            pickAirplaneMode()
            look("4-chosen")
            XCTAssertTrue(tapAny("Run Immediately"), "No Run Immediately")
            XCTAssertTrue(tapAny("Next"), "No way on")
            look("5-next")
            findStartDrive()
        }
    }

    /// The way the Drive page tells it: search for Carglance, then add Start drive.
    private func findStartDrive() {
        let search = shortcuts.searchFields.firstMatch
        XCTAssertTrue(tap(search), "No search for actions")
        tapAny("Continue", timeout: 0)
        search.typeText("Carglance")
        look("7-carglance")
        XCTAssertTrue(shortcuts.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'Start drive'")).firstMatch.waitForExistence(timeout: 10), "Start drive is not there")
    }

    private func pickAirplaneMode() {
        let row = shortcuts.staticTexts["Airplane Mode"].firstMatch
        for _ in 0..<4 where !row.exists || row.frame.maxY > shortcuts.frame.maxY - 140 {
            let finger = shortcuts.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.6))
            finger.press(forDuration: 0.05, thenDragTo: finger.withOffset(CGVector(dx: 0, dy: -200)))
        }
        XCTAssertTrue(tap(row), "Nothing to choose")
    }
}
