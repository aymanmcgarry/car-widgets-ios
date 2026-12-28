import SwiftUI

/// Picks the right face for a widget from what the person has set up.
struct WidgetFace: View {
    let kind: WidgetKindID
    let setup: Setup
    var date = WidgetFace.now
    /// True in a real widget, where the buttons on it work.
    var taps = false

    /// The time in the previews. The store pictures ask for 9:41, like the clock above them.
    static var now: Date {
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-time") { return Calendar.current.date(bySettingHour: 9, minute: 41, second: 0, of: .now) ?? .now }
        #endif
        return .now
    }

    var body: some View {
        switch kind {
        case .photo:
            PhotoFace(image: setup.photo(at: date).flatMap { UIImage(contentsOfFile: Store.picture(of: $0, at: date).path) })
        case .clock:
            ClockFace(date: date, style: setup.shownClockStyle, glow: setup.glow(for: .clock))
        case .dates:
            let next = setup.nextDate(at: date)
            CountdownFace(title: next?.title ?? String(localized: "Registration"),
                          text: CountdownText(to: next?.day.date() ?? date.addingTimeInterval(12 * 86400), now: date, mustBeDone: next?.repeats != .never),
                          glow: setup.glow(for: .dates))
        case .drive:
            DriveFace(live: setup.live, date: date, glow: setup.glow(for: .drive), taps: taps)
        case .parking:
            ParkingFace(live: setup.live, date: date, glow: setup.glow(for: .parking), taps: taps)
        case .service:
            ServiceFace(note: setup.service.map(\.orExample) ?? .example, glow: setup.glow(for: .service))
        case .facts:
            FactsFace(facts: setup.facts.isEmpty ? .example : setup.facts, glow: setup.glow(for: .facts))
        case .name:
            NameFace(name: setup.carName.isEmpty ? String(localized: "My ride") : setup.carName, glow: setup.glow(for: .name))
        }
    }
}

/// Shown before the person has filled in their own, in the app and in Apple's list of widgets.
extension ServiceNote {
    static var example: ServiceNote { ServiceNote(mileage: 62_500, inKilometers: usesKilometers) }
    /// Until there is a mileage or a day, the preview keeps the one from the example.
    var orExample: ServiceNote {
        var note = self
        if isEmpty { note.mileage = Self.example.mileage }
        return note
    }
    /// Miles in the United States and the United Kingdom.
    static var usesKilometers: Bool { Locale.current.measurementSystem == .metric }
}
extension CarFacts {
    static var example: CarFacts {
        CarFacts(front: String(localized: "35 psi"), rear: String(localized: "33 psi"), fuel: String(localized: "Unleaded"), height: String(localized: "6 ft 8 in"))
    }
}
