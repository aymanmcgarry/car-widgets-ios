import Foundation

enum WidgetKindID: String, Codable, CaseIterable, Identifiable {
    case photo, clock, countdown, name

    var id: String { rawValue }
    var title: String { rawValue.capitalized }
    var needsPlus: Bool { self == .countdown || self == .name }
}

enum ClockStyle: String, Codable, CaseIterable, Identifiable {
    case ring, dial, digits, bar, date

    var id: String { rawValue }
    var title: String { rawValue.capitalized }
    var needsPlus: Bool { self != .ring }
}

/// Everything a person has set up. Saved as one small file on the phone.
struct Setup: Codable, Equatable {
    static let maxPhotos = 20

    var hasPlus = false
    var carName = ""
    var photos: [String] = []
    var glow = Glow.pink
    var widgetGlow: [String: Glow] = [:]
    var clockStyle = ClockStyle.ring
    var countdownTitle = ""
    var countdownDate: Date?

    // The rules for free and Plus live here, so the app and the widgets always agree.

    var shownPhotos: [String] { hasPlus ? photos : Array(photos.prefix(1)) }
    var shownClockStyle: ClockStyle { hasPlus ? clockStyle : .ring }
    var photoLimit: Int { hasPlus ? Setup.maxPhotos : 1 }

    func glow(for kind: WidgetKindID) -> Glow {
        guard hasPlus else { return glow }
        if let own = widgetGlow[kind.rawValue] { return own }
        switch kind {
        case .countdown: return .sky
        case .name: return .violet
        case .photo, .clock: return glow
        }
    }
    /// Without Plus, one color is used everywhere.
    mutating func setGlow(_ value: Glow, for kind: WidgetKindID) {
        if hasPlus { widgetGlow[kind.rawValue] = value } else { glow = value }
    }
    func isLocked(_ kind: WidgetKindID) -> Bool { kind.needsPlus && !hasPlus }

    /// Widgets with nothing to show until the person fills them in.
    func isUnset(_ kind: WidgetKindID) -> Bool {
        switch kind {
        case .countdown: countdownDate == nil
        case .name: carName.isEmpty
        case .photo, .clock: false
        }
    }

    /// The photo to show at a given time. Photos take turns, one an hour.
    func photo(at date: Date) -> String? {
        let list = shownPhotos
        guard !list.isEmpty else { return nil }
        let hour = Int(date.timeIntervalSinceReferenceDate / 3600)
        return list[((hour % list.count) + list.count) % list.count]
    }
}

/// What the countdown says on a given day.
struct CountdownText: Equatable {
    let big: String
    let small: String
    let progress: Double

    init(to target: Date, now: Date, calendar: Calendar = .current) {
        let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: now),
                                           to: calendar.startOfDay(for: target)).day ?? 0
        switch days {
        case 0: (big, small) = ("Today", "")
        case 1: (big, small) = ("1", "day to")
        case 2...: (big, small) = ("\(days)", "days to")
        case -1: (big, small) = ("1", "day since")
        default: (big, small) = ("\(-days)", "days since")
        }
        // The ring fills over the last 30 days.
        progress = days <= 0 ? 1 : max(0.04, 1 - Double(min(days, 30)) / 30)
    }
}

/// The time without AM or PM, in the person's own 12 or 24 hour style: 9:41, 21:41.
func clockParts(_ date: Date, uses24Hours: Bool, calendar: Calendar = .current) -> (hour: String, minute: String) {
    let parts = calendar.dateComponents([.hour, .minute], from: date)
    let hour = parts.hour ?? 0
    return (uses24Hours ? String(format: "%02d", hour) : "\(hour % 12 == 0 ? 12 : hour % 12)", String(format: "%02d", parts.minute ?? 0))
}

/// True when the phone is set to 24-hour time.
var phoneUses24Hours: Bool {
    DateFormatter.dateFormat(fromTemplate: "j", options: 0, locale: .current)?.contains("a") == false
}

/// How much of the day has passed, from 0 to 1.
func dayProgress(_ date: Date, calendar: Calendar = .current) -> Double {
    let parts = calendar.dateComponents([.hour, .minute], from: date)
    return Double((parts.hour ?? 0) * 60 + (parts.minute ?? 0)) / 1440
}
