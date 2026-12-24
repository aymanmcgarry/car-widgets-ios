import SwiftUI

/// Picks the right face for a widget from what the person has set up.
struct WidgetFace: View {
    let kind: WidgetKindID
    let setup: Setup
    var date = Date.now

    var body: some View {
        switch kind {
        case .photo:
            PhotoFace(image: setup.photo(at: date).flatMap { UIImage(contentsOfFile: Store.photoURL($0).path) })
        case .clock:
            ClockFace(date: date, style: setup.shownClockStyle, glow: setup.glow(for: .clock))
        case .countdown:
            CountdownFace(title: setup.countdownTitle.isEmpty ? String(localized: "Road trip") : setup.countdownTitle,
                          text: CountdownText(to: setup.countdownDate ?? date.addingTimeInterval(12 * 86400), now: date),
                          glow: setup.glow(for: .countdown))
        case .name:
            NameFace(name: setup.carName.isEmpty ? String(localized: "My ride") : setup.carName, glow: setup.glow(for: .name))
        }
    }
}
