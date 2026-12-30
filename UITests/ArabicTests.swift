import XCTest

/// Runs only with `scripts/simulator.sh arabic`. The other tests walk through the app in Arabic there too.
final class ArabicTests: XCTestCase {
    /// Names that stay in Latin letters.
    private let names = ["Plus", "Carglance", "iPhone", "CarPlay", "iOS", "App Store", "Apple", "Bill Abbott", "CC BY", "MOT"]

    func testEveryScreenIsArabicAndMirrored() throws {
        guard Words.bundle != nil else { throw XCTSkip("Only on a simulator set to Arabic") }
        continueAfterFailure = true
        try visitEveryScreen(start("-demo", "-nostore")) { screen in
            let app = XCUIApplication(), window = app.windows.firstMatch.frame
            check(try app.snapshot(), screen, window)
            for name in ["Back", "Close"] {
                let button = app.buttons[t(name)].firstMatch
                if button.exists { XCTAssertGreaterThan(button.frame.midX, window.midX, "\(screen): \(name) belongs on the right") }
            }
        }
    }

    private func check(_ element: XCUIElementSnapshot, _ screen: String, _ window: CGRect) {
        var words = element.label
        for name in names { words = words.replacingOccurrences(of: name, with: "") }
        if [.staticText, .button, .textField, .image].contains(element.elementType),
           words.range(of: "[A-Za-z]{2,}", options: .regularExpression) != nil {
            // Pictures without a text of their own carry the name of their symbol, which nobody hears.
            if element.elementType == .image { print("ARABIC picture | \(screen) | \(element.label)") }
            else { XCTFail("\(screen): not in Arabic: \(element.label)") }
        }
        if element.elementType == .staticText, !element.label.isEmpty, element.frame.width == 0, element.frame.height > 0 {
            XCTFail("\(screen): no room for: \(element.label)")
        }
        if element.elementType == .staticText, element.frame.width > 0, element.frame.minX < window.minX - 1 || element.frame.maxX > window.maxX + 1 {
            print("ARABIC past the edge | \(screen) | \(element.label) | \(element.frame)")
        }
        element.children.forEach { check($0, screen, window) }
    }
}
