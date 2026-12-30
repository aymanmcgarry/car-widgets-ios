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
        XCTAssertEqual(Store.loadLive(), Live())
        _ = try await StartDrive().perform()
        let start = Store.loadLive().driveStart
        _ = try await StopDrive().perform()
        model.readLive()
        XCTAssertNil(model.setup.live.driven(at: .now))
        _ = try await StartDrive().perform()
        model.readLive()
        XCTAssertEqual(model.setup.live.driveStart, start, "A lost connection does not start the two hours again")
        XCTAssertNotNil(model.setup.live.driven(at: .now))
    }

    /// Plus can be bought before anything is typed. The next page is then the one to fill in.
    func testBuyingPlusForAnEmptyWidgetOpensIt() {
        let model = AppModel()
        for (kind, page) in [(WidgetKindID.service, Screen.edit(.service)), (.weather, .weather)] {
            model.openPlus(for: kind)
            model.plusBought()
            XCTAssertEqual(model.path, [page])
        }
        model.openPlus(for: .service)
        model.update { $0.facts.fuel = "Diesel" }
        model.plusBought()
        XCTAssertEqual(model.path, [], "Nothing left to fill in")
        model.openPlus(for: .dates)
        model.plusBought()
        XCTAssertEqual(model.path, [])
    }

    func testTheServicePreviewKeepsTheExample() {
        let started = ServiceNote(title: "Brakes", inKilometers: true).orExample
        XCTAssertEqual([started.title, started.unit], ["Brakes", "km"])
        XCTAssertEqual(started.mileage, 62_500, "The preview keeps the example until there is something to show")
        XCTAssertNil(ServiceNote(day: Day(year: 2027, month: 3, day: 5)).orExample.mileage)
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
