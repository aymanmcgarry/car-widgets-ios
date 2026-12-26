import SwiftUI

/// Picks the right face for a widget from what the person has set up.
struct WidgetFace: View {
    let kind: WidgetKindID
    let setup: Setup
    var date = WidgetFace.now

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
        case .name:
            NameFace(name: setup.carName.isEmpty ? String(localized: "My ride") : setup.carName, glow: setup.glow(for: .name))
        }
    }
}
