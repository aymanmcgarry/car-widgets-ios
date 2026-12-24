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
            CountdownFace(title: setup.countdownTitle.isEmpty ? "Road trip" : setup.countdownTitle,
                          text: CountdownText(to: setup.countdownDate ?? date.addingTimeInterval(12 * 86400), now: date),
                          glow: setup.glow(for: .countdown))
        case .name:
            NameFace(name: setup.carName.isEmpty ? "My ride" : setup.carName, glow: setup.glow(for: .name))
        }
    }
}

extension WidgetKindID {
    /// When the widget has to redraw, and when iPhone should ask again. Nil means only when something changes.
    func updates(from now: Date, setup: Setup, calendar: Calendar = .current) -> (dates: [Date], next: Date?) {
        switch self {
        case .clock:
            let minute = calendar.dateInterval(of: .minute, for: now)?.start ?? now
            let dates = [now] + (1...120).map { minute.addingTimeInterval(Double($0) * 60) }
            return (dates, dates.last)
        case .photo:
            guard setup.shownPhotos.count > 1 else { return ([now], nil) }
            // Same hour steps as Setup.photo(at:).
            let hour = (now.timeIntervalSinceReferenceDate / 3600).rounded(.down)
            let dates = [now] + (1...6).map { Date(timeIntervalSinceReferenceDate: (hour + Double($0)) * 3600) }
            return (dates, dates.last)
        case .countdown:
            guard !setup.isLocked(self) else { return ([now], nil) }
            let midnight = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: now))
            return ([now], midnight)
        case .name:
            return ([now], nil)
        }
    }
}
