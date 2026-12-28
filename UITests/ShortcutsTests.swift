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
            let found = shortcuts.descendants(matching: .any).matching(NSPredicate(format: "label ==[c] %@ OR label BEGINSWITH[c] %@", name, name + ",")).allElementsBoundByIndex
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
        shortcuts.launch()
        XCTAssertTrue(shortcuts.wait(for: .runningForeground, timeout: 30))
        for _ in 0..<3 { tapAny("Continue", "Get Started", "Not Now", timeout: 0); sleep(2) }
        look("1-open")
        if #available(iOS 27, *) {
            tapAny("Create Shortcut", "New Shortcut", "Add", "plus")
        } else {
            tapAny("Automation")
            look("2-automation")
            tapAny("New Automation", "Create Personal Automation", "Add")
        }
        look("3-new")
        if #available(iOS 27, *) { tapAny("Automation", "Automations"); look("4-triggers") }
        let search = shortcuts.searchFields.firstMatch
        if search.waitForExistence(timeout: 4) { search.tap(); search.typeText("CarPlay") }
        look("5-search")
        let carPlay = tapAny("CarPlay")
        look("6-carplay")
        XCTAssertTrue(carPlay, "No CarPlay to choose")
        tapAny("Disconnects")
        look("7-disconnects")
        tapAny("Run Immediately")
        tapAny("Next", "Done", "Add")
        look("8-next")
        tapAny("New Blank Automation", "Create New Shortcut")
        look("9-actions")
        if search.waitForExistence(timeout: 4) { search.tap(); search.typeText("Carglance"); look("10-carglance") }
        tapAny("Start drive")
        look("11-added")
        tapAny("Info", "Details", "Shortcut Details")
        look("12-info")
        tapAny("Privacy")
        look("13-privacy")
    }
}
