import Foundation

/// Words people see, in their own language once the app has it. Without a translation they stay as written.
func localized(_ english: String) -> String { Bundle.main.localizedString(forKey: english, value: nil, table: nil) }

enum WidgetKindID: String, Codable, CaseIterable, Identifiable {
    case photo, clock, countdown, name

    var id: String { rawValue }
    var title: String {
        switch self {
        case .photo: localized("Photo")
        case .clock: localized("Clock")
        case .countdown: localized("Countdown")
        case .name: localized("Name")
        }
    }
    var needsPlus: Bool { self == .countdown || self == .name }
}

enum ClockStyle: String, Codable, CaseIterable, Identifiable {
    case ring, dial, digits, bar, date
    // One more in every monthly update, see Drop.
    case gauge, flip, orbit

    var id: String { rawValue }
    var title: String {
        switch self {
        case .ring: localized("Ring")
        case .dial: localized("Dial")
        case .digits: localized("Digits")
        case .bar: localized("Bar")
        case .date: localized("Date")
        case .gauge: localized("Gauge")
        case .flip: localized("Flip")
        case .orbit: localized("Orbit")
        }
    }
    var needsPlus: Bool { self != .ring }
}

/// What is behind the car in a photo widget.
enum Backdrop: String, Codable, CaseIterable, Identifiable {
    case night, aurora, rain, grid

    var id: String { rawValue }
    var needsPlus: Bool { self != .night }
    var title: String {
        switch self {
        case .night: localized("Night glow")
        case .aurora: localized("Northern lights")
        case .rain: localized("City rain")
        case .grid: localized("Neon grid")
        }
    }
}

/// What one monthly update adds to Plus: a scene and a clock style. Only what is in this version is listed here.
/// The next ones wait in the Later folder, which is not part of the app.
struct Drop: Identifiable, Equatable {
    let scene: Backdrop
    let clock: ClockStyle

    var id: String { scene.rawValue }

    /// Newest first.
    static let all = [
        Drop(scene: .aurora, clock: .gauge),
        Drop(scene: .rain, clock: .flip),
        Drop(scene: .grid, clock: .orbit),
    ]
    static let newest = all[0]
}

/// What Apple last said about someone's plan.
struct PlanNews: Equatable {
    var paidUntil: Date
    /// Goes on by itself until Apple says otherwise, also while the phone is offline.
    var renews = true
    var isRefunded = false
    /// The card failed. Apple keeps trying, and may give some extra days.
    var cardFailed = false
    var extraDaysUntil: Date?

    /// The moment Plus stops. Nil when no end is known.
    var end: Date? {
        if isRefunded { return .distantPast }
        if let extraDaysUntil { return extraDaysUntil }
        return renews && !cardFailed ? nil : paidUntil
    }
    func apply(to setup: inout Setup, now: Date = .now) {
        setup.hasPlus = end.map { $0 > now } ?? true
        setup.plusEnds = setup.hasPlus ? end : nil
    }
}

/// Everything a person has set up. Saved as one small file on the phone.
struct Setup: Codable, Equatable {
    static let maxPhotos = 20
    /// Goes up when the saved file changes shape. Then `init(from:)` brings older files up to date.
    static let currentVersion = 1

    var version = currentVersion

    var hasPlus = false
    /// Set once Plus is known to stop, for example after canceling.
    var plusEnds: Date?
    var carName = ""
    var photos: [String] = []
    var glow = Glow.pink
    var widgetGlow: [String: Glow] = [:]
    var clockStyle = ClockStyle.ring
    var countdownTitle = ""
    var countdownDay: Day?

    var countdownDate: Date? {
        get { countdownDay?.date() }
        set { countdownDay = newValue.map { Day($0) } }
    }

    /// The setup as it counts at a moment. Plus with an end date stops by itself, also in a widget while the app is closed.
    func counted(at date: Date) -> Setup {
        var setup = self
        if let plusEnds, plusEnds <= date { setup.hasPlus = false }
        return setup
    }

    // The rules for free and Plus live here, so the app and the widgets always agree.

    var shownPhotos: [String] { hasPlus ? photos : Array(photos.prefix(1)) }
    var shownClockStyle: ClockStyle { hasPlus ? clockStyle : .ring }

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

extension Setup {
    private enum CodingKeys: String, CodingKey {
        case version, hasPlus, plusEnds, carName, photos, glow, widgetGlow, clockStyle, countdownTitle, countdownDay
    }

    /// Reads each part by itself, so one damaged or missing part never costs the person the rest.
    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        func read<Value: Decodable>(_ key: CodingKeys) -> Value? { try? values.decodeIfPresent(Value.self, forKey: key) }
        self.init()
        // There is only version 1 so far, so nothing has to be changed yet.
        hasPlus = read(.hasPlus) ?? hasPlus
        plusEnds = read(.plusEnds)
        carName = read(.carName) ?? carName
        photos = read(.photos) ?? photos
        glow = read(.glow) ?? glow
        widgetGlow = read(.widgetGlow) ?? widgetGlow
        clockStyle = read(.clockStyle) ?? clockStyle
        countdownTitle = read(.countdownTitle) ?? countdownTitle
        countdownDay = read(.countdownDay)
    }
}

/// A day on the calendar, such as January 5, 2027. It stays that day when the person travels to another time zone.
struct Day: Codable, Equatable {
    let year: Int, month: Int, day: Int

    init(year: Int, month: Int, day: Int) { (self.year, self.month, self.day) = (year, month, day) }
    init(_ date: Date, calendar: Calendar = .here) {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        (year, month, day) = (parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }
    func date(calendar: Calendar = .here) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day)) ?? .now
    }
}

extension Calendar {
    /// Counts days the same way for everyone, also on phones set to another calendar.
    static var here: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        return calendar
    }
}

/// What the countdown says on a given day.
struct CountdownText: Equatable {
    let big: String
    let small: String
    let progress: Double

    init(to target: Date, now: Date, calendar: Calendar = .here) {
        let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: now),
                                           to: calendar.startOfDay(for: target)).day ?? 0
        switch days {
        case 0: (big, small) = (localized("Today"), "")
        case 1: (big, small) = ("1", localized("day to"))
        case 2...: (big, small) = ("\(days)", localized("days to"))
        case -1: (big, small) = ("1", localized("day since"))
        default: (big, small) = ("\(-days)", localized("days since"))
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
func uses24Hours(_ locale: Locale = .current) -> Bool {
    DateFormatter.dateFormat(fromTemplate: "j", options: 0, locale: locale)?.contains("H") == true
}

/// How much of the day has passed, from 0 to 1.
func dayProgress(_ date: Date, calendar: Calendar = .current) -> Double {
    let parts = calendar.dateComponents([.hour, .minute], from: date)
    return Double((parts.hour ?? 0) * 60 + (parts.minute ?? 0)) / 1440
}

/// The six colors a person can pick.
enum Glow: String, Codable, CaseIterable, Identifiable {
    case pink, orange, violet, sky, mint, white

    var id: String { rawValue }
    var name: String {
        switch self {
        case .pink: localized("Pink")
        case .orange: localized("Orange")
        case .violet: localized("Violet")
        case .sky: localized("Sky")
        case .mint: localized("Mint")
        case .white: localized("White")
        }
    }

    var hex: UInt32 {
        switch self {
        case .pink: 0xFF4FA0
        case .orange: 0xFF9A4A
        case .violet: 0x7A5CFF
        case .sky: 0x38D6FF
        case .mint: 0x33D6A6
        case .white: 0xEEF1FF
        }
    }
    /// The second color of the gradient.
    var partner: UInt32 {
        switch self {
        case .pink: 0xFF9A4A
        case .orange: 0xFF4F7B
        case .violet: 0xF02C8C
        case .sky: 0x7A5CFF
        case .mint: 0x38D6FF
        case .white: 0xA9B2D8
        }
    }
    /// The two colors behind the name, dark enough for white letters.
    var nameColors: (UInt32, UInt32) {
        switch self {
        case .pink: (0xF02C8C, 0xE0452B)
        case .orange: (0xE8622A, 0xB83280)
        case .violet: (0x6A2CF5, 0xF02C8C)
        case .sky: (0x2F5BF0, 0x0E86C4)
        case .mint: (0x0B7F6B, 0x1D5FBF)
        case .white: (0x5A639C, 0x2C2766)
        }
    }
}

extension WidgetKindID {
    /// When the widget has to redraw, and when iPhone should ask again. Nil means only when something changes.
    func updates(from now: Date, setup: Setup, calendar: Calendar = .here) -> (dates: [Date], next: Date?) {
        var (dates, next) = plainUpdates(from: now, setup: setup, calendar: calendar)
        // The widget goes back to the free look at the moment Plus stops.
        if setup.hasPlus, let ends = setup.plusEnds, ends > now, next.map({ ends <= $0 }) ?? true {
            if !dates.contains(ends) { dates = (dates + [ends]).sorted() }
            next = next ?? ends
        }
        return (dates, next)
    }

    private func plainUpdates(from now: Date, setup: Setup, calendar: Calendar) -> (dates: [Date], next: Date?) {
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
