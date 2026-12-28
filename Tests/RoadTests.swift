import XCTest
@testable import Carglance

/// The Drive and Parking widgets have buttons, so the widget and the app both change what is saved.
@MainActor
final class RoadTests: XCTestCase {
    override func setUp() async throws { Store.save(Setup()); Store.save(Live()) }
    override func tearDown() async throws { Store.save(Setup()); Store.save(Live()) }

    func testTheButtonsOnTheWidgetsChangeWhatTheAppShows() async throws {
        let model = AppModel()
        _ = try await StartDrive().perform()
        XCTAssertNil(model.setup.live.driveStart)
        model.readLive()
        XCTAssertNotNil(model.setup.live.driven(at: .now), "The app hears of it when it comes back")
        _ = try await ParkCar(minutes: 120).perform()
        model.readLive()
        XCTAssertNil(model.setup.live.driven(at: .now))
        XCTAssertEqual(model.setup.live.minutesLeft(at: .now), 120)
        _ = try await LeaveSpot().perform()
        _ = try await StartDrive().perform()
        _ = try await StopDrive().perform()
        model.readLive()
        XCTAssertEqual(model.setup.live, Live())
    }

    func testATapOnAWidgetIsNotLostInTheApp() async throws {
        let model = AppModel()
        _ = try await StartDrive().perform()
        // The app does not know yet, and saves something else.
        model.update { $0.carName = "Midnight" }
        XCTAssertNotNil(Store.loadLive().driveStart, "Saving in the app leaves the drive alone")
        _ = try await ParkCar(minutes: 60).perform()
        XCTAssertEqual(Store.load().carName, "Midnight", "A tap leaves the rest alone")
        model.updateLive { $0.spot = "Level 3" }
        XCTAssertEqual(Store.loadLive().minutesLeft(at: .now), 60, "The app adds the spot to the time from the widget")
        model.deleteEverything()
        XCTAssertEqual(Store.load(), Setup())
    }
}
