import SwiftUI

/// Picks the right face for a widget from what the person has set up.
struct WidgetFace: View {
    let kind: WidgetKindID
    let setup: Setup
    var date = Date.now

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
