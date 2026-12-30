import XCTest

/// Taps all over the app for five minutes. It must not close by itself or get stuck.
final class RandomTapTests: XCTestCase {
    func testFiveMinutes() {
        continueAfterFailure = false
        let app = start("-demo", "-nostore")
        XCTAssertTrue(app.buttons["Settings"].waitForExistence(timeout: 20))
        var seed = UInt64(Date.now.timeIntervalSince1970)
        print("RANDOM seed \(seed)")
        func random() -> Double {
            seed = seed &* 6364136223846793005 &+ 1442695040888963407
            return Double(seed >> 33) / Double(UInt64(1) << 31)
        }
        let end = Date.now.addingTimeInterval(300)
        var taps = 0
        while Date.now < end {
            // Links open Safari. Come back and go on.
            if app.state == .runningBackground || app.state == .runningBackgroundSuspended { app.activate() }
            guard app.wait(for: .runningForeground, timeout: 10) else {
                snap("random-closed")
                return XCTFail("The app closed after \(taps) taps")
            }
            let point = app.coordinate(withNormalizedOffset: CGVector(dx: 0.03 + random() * 0.94, dy: 0.06 + random() * 0.9))
            if random() < 0.12 {
                point.press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: random(), dy: 0.1 + random() * 0.8)))
            } else {
                point.tap()
            }
            taps += 1
        }
        print("RANDOM \(taps) taps")
        snap("random-end")
        app.activate()
        // The way home must still work from wherever this ended.
        let settings = app.buttons["Settings"]
        for _ in 0..<14 where !(settings.exists && settings.isHittable) {
            var found = false
            for way in ["OK", "Cancel", "Close", "Back", "Looks good", "Done", "Look around first"] {
                let buttons = app.buttons.matching(NSPredicate(format: "label == %@", way)).allElementsBoundByIndex
                if let top = buttons.last(where: { $0.isHittable }) { top.tap(); found = true; break }
            }
            // An open calendar or menu closes with a tap beside it, and a page scrolls up. Above the black island, which may keep the tap.
            if !found { app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0)).withOffset(CGVector(dx: 0, dy: 10)).tap() }
            sleep(1)
        }
        snap("random-home")
        if !settings.isHittable { print(app.debugDescription) }
        XCTAssertTrue(settings.isHittable, "Stuck after \(taps) taps")
    }
}
