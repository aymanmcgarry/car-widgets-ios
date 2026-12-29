import XCTest

/// The Drive page tells people which buttons to tap in Apple's Shortcuts app. Apple changes them now and then,
/// so this walks through that app and keeps a picture and the names of the buttons at each step.
/// A simulated iPhone shows no app's own actions here, because its apps carry no team signature. `scripts/simulator.sh`
/// checks that Apple's build tool found ours. Adding Start drive itself takes a real iPhone.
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
    private func tapAny(_ names: String..., timeout: TimeInterval = 15) -> Bool {
        let end = Date.now.addingTimeInterval(timeout)
        repeat {
            for name in names {
                let found = shortcuts.descendants(matching: .any).matching(NSPredicate(format: "label ==[c] %@ OR label BEGINSWITH[c] %@ OR label ENDSWITH[c] %@", name, name + ",", ", " + name)).allElementsBoundByIndex
                if let button = found.last(where: \.isHittable) { button.tap(); return true }
            }
            if timeout > 0 { sleep(1) }  // Shortcuts fills its pages late on a busy Mac
        } while Date.now < end
        return false
    }

    func testTheStepsForAnAutomation() throws {
        if Words.bundle != nil { throw XCTSkip("Apple's app is in English here") }
        continueAfterFailure = true
        shortcuts.launch()
        XCTAssertTrue(shortcuts.wait(for: .runningForeground, timeout: 30))
        for _ in 0..<3 { tapAny("Continue", "Get Started", "Not Now", timeout: 0); sleep(2) }
        look("1-open")
        // A simulated iPhone has never met a car, so Apple leaves CarPlay out. Airplane Mode is set up the same way.
        if #available(iOS 27, *) {
            XCTAssertTrue(tapAny("Create Shortcut", "New Shortcut"), "No plus")
            look("2-new")
            // On a new iPhone this page can still say "Preparing support for describe a shortcut". Opening it again shows the choices.
            var isOpen = tapAny("Automation")
            for _ in 0..<5 where !isOpen {
                tapAny("Back")
                sleep(10)
                tapAny("Create Shortcut", "New Shortcut")
                isOpen = tapAny("Automation")
            }
            XCTAssertTrue(isOpen, "No Automation")
            look("3-triggers")
            pickAirplaneMode()
            look("4-chosen")
            // The arrow behind "On" shows and hides the options. Its own frame can lie off the screen, so it is tapped by its place.
            let notify = shortcuts.switches["Notify"].firstMatch
            if !notify.exists {
                shortcuts.buttons["State"].firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 1, dy: 0.5)).withOffset(CGVector(dx: 20, dy: 0)).tap()
            }
            XCTAssertTrue(notify.waitForExistence(timeout: 5), "No options")
            look("4-more")
            // It runs without asking from the start. If Apple changes that, the Drive page needs a step for it.
            XCTAssertEqual(notify.value as? String, "0")
            XCTAssertEqual(shortcuts.switches["Automation"].firstMatch.value as? String, "1")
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
        }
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
