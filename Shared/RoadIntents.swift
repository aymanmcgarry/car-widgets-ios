import AppIntents
import WidgetKit

/// What the buttons on the Drive and Parking widgets do. Shortcuts offers the same actions, so a drive can start by itself
/// when the iPhone connects to the car.

private func change(_ change: (inout Live) -> Void) {
    var live = Store.loadLive()
    change(&live)
    Store.save(live)
    // The widget that was tapped redraws by itself. The other one has to hear of it.
    for kind in [WidgetKindID.drive, .parking] { WidgetCenter.shared.reloadTimelines(ofKind: kind.rawValue) }
}

struct StartDrive: AppIntent {
    static let title: LocalizedStringResource = "Start drive"
    static let description = IntentDescription("Starts the time on the Drive widget.")

    func perform() async throws -> some IntentResult {
        change { $0.startDrive(at: .now) }
        return .result()
    }
}

struct StopDrive: AppIntent {
    static let title: LocalizedStringResource = "Stop drive"
    static let description = IntentDescription("Stops the time on the Drive widget.")

    func perform() async throws -> some IntentResult {
        change { $0.stopDrive(at: .now) }
        return .result()
    }
}

struct ParkCar: AppIntent {
    static let title: LocalizedStringResource = "Park"
    static let description = IntentDescription("Starts the meter on the Parking widget.")
    @Parameter(title: "Minutes", default: 60, inclusiveRange: (1, 1440)) var minutes: Int

    init() {}
    init(minutes: Int) { self.minutes = minutes }

    func perform() async throws -> some IntentResult {
        change { $0.park(at: "", from: .now, until: Date.now.addingTimeInterval(Double(minutes) * 60)) }
        return .result()
    }
}

struct LeaveSpot: AppIntent {
    static let title: LocalizedStringResource = "End parking"
    static let description = IntentDescription("Clears the Parking widget.")

    func perform() async throws -> some IntentResult {
        change { $0.leaveSpot() }
        return .result()
    }
}
