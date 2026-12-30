import Foundation

/// Words people see, in their own language once the app has it. Without a translation they stay as written.
func localized(_ english: String) -> String { Bundle.main.localizedString(forKey: english, value: nil, table: nil) }

/// The same for words after a number. Arabic has other words after 2, 3 and 12.
func localized(_ english: String, after count: Int) -> String {
    let form = switch count % 100 {
    case 2 where count == 2: "two"
    case 3...10: "few"
    case 11...99: "many"
    default: "other"
    }
    return Bundle.main.localizedString(forKey: "\(english)|\(form)", value: localized(english), table: nil)
}

/// A number the way this person writes it: 7, or ٧ in Saudi Arabia.
func digits(_ number: Int, atLeast length: Int = 1, locale: Locale = .current) -> String {
    number.formatted(.number.grouping(.never).precision(.integerLength(length...)).locale(locale))
}

enum WidgetKindID: String, Codable, CaseIterable, Identifiable {
    case photo, clock, dates, weather, drive, parking, service

    var id: String { rawValue }
    var title: String {
        switch self {
        case .photo: localized("Photo")
        case .clock: localized("Clock")
        case .dates: localized("Dates")
        case .drive: localized("Drive")
        case .parking: localized("Parking")
        case .service: localized("Car card")
        case .weather: localized("Weather")
        }
    }
    var needsPlus: Bool { self == .weather || self == .service }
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
    case night, sky
    // Photos of real places, and one showroom made in 3D (owner, December 29, 2026).
    case track, desert, garage, showroom, coast, skyline, canyon, sunset, snow, rooftop, lastlap, autumn, golden, hangar, workshop
    // One more in every monthly update, see Drop.
    case aurora, rain, grid

    var id: String { rawValue }
    /// Free scenes: the first one, the sky that follows the clock (owner, December 24, 2026) and three photos.
    static let free: [Backdrop] = [.night, .sky, .track, .desert, .garage]
    static let photos: [Backdrop] = [.track, .desert, .garage, .showroom, .coast, .skyline, .canyon, .sunset, .snow, .rooftop, .lastlap, .autumn, .golden, .hangar, .workshop]
    var needsPlus: Bool { !Self.free.contains(self) }
    var isPhoto: Bool { Self.photos.contains(self) }
    /// Places with a road. A car seen from the side stands along it, a car seen from the front drives out of it, so there are two pictures.
    var hasTwoViews: Bool { [.track, .desert, .garage, .coast, .canyon, .sunset, .snow, .lastlap, .autumn, .golden].contains(self) }
    var title: String {
        switch self {
        case .night: localized("Night glow")
        case .sky: localized("Live sky")
        case .track: localized("Track day")
        case .desert: localized("Dry lake")
        case .garage: localized("White garage")
        case .showroom: localized("Showroom")
        case .coast: localized("Ocean drive")
        case .skyline: localized("City lights")
        case .canyon: localized("Canyon wall")
        case .sunset: localized("Sunset coast")
        case .snow: localized("Snow forest")
        case .rooftop: localized("Rooftop at dusk")
        case .lastlap: localized("Last lap")
        case .autumn: localized("Autumn road")
        case .golden: localized("Golden hour")
        case .hangar: localized("Hangar")
        case .workshop: localized("Workshop")
        case .aurora: localized("Northern lights")
        case .rain: localized("City rain")
        case .grid: localized("Neon grid")
        }
    }
}

/// How the car stands in someone's photo.
enum CarView: String, Codable, CaseIterable, Identifiable {
    case side, front

    var id: String { rawValue }
    /// Seen from the side a car is long and low. From the front, or at an angle, it is shorter and taller.
    init(width: Double, height: Double) { self = width > height * 2.6 ? .side : .front }
}

/// Where the car stands in a scene, as parts of the widget's side.
/// The words end at 0.42. A low car stays below them by itself. A tall one, such as an SUV, moves down a little and gets smaller,
/// so its roof does not run into the time, the date or the weather.
struct CarSpot: Equatable {
    static let endOfWords = 0.42
    let width: Double, height: Double
    /// Where the wheels stand.
    let ground: Double

    /// `shape` is the height of the car divided by its width.
    init(shape: Double, ground usual: Double, zoom: Double = 1) {
        let lowest = 0.83, height = min(0.9 * shape, lowest - Self.endOfWords)
        self.height = height * zoom
        width = height / shape * zoom
        ground = max(usual, min(lowest, Self.endOfWords + height))
    }
}

/// What stands on the photo widget, next to the car.
struct PhotoWords: Codable, Equatable {
    var time = true, date = true, name = true
}

/// The time of day, for the scene whose sky follows the clock.
enum DayPart: String, CaseIterable, Identifiable {
    case dawn, day, sunset, dusk, night

    /// The hour each one starts. The night goes on until dawn.
    private static let starts: [(hour: Int, part: DayPart)] = [(5, .dawn), (8, .day), (17, .sunset), (19, .dusk), (21, .night)]

    init(at date: Date, calendar: Calendar = .here) {
        let hour = calendar.component(.hour, from: date)
        self = Self.starts.last { $0.hour <= hour }?.part ?? .night
    }

    /// The next moments the sky changes.
    static func changes(after now: Date, count: Int = 5, calendar: Calendar = .here) -> [Date] {
        let today = calendar.startOfDay(for: now)
        let all = (0...(count / 5 + 1)).flatMap { days in
            starts.compactMap { start in
                calendar.date(byAdding: .day, value: days, to: today).flatMap { calendar.date(bySettingHour: start.hour, minute: 0, second: 0, of: $0) }
            }
        }
        return Array(all.filter { $0 > now }.prefix(count))
    }

    var id: String { rawValue }
    var title: String {
        switch self {
        case .dawn: localized("Dawn")
        case .day: localized("Day")
        case .sunset: localized("Sunset")
        case .dusk: localized("Dusk")
        case .night: localized("Night")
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
    /// The money went back, or it was never paid because a parent said no.
    var isRefunded = false
    /// The card failed. Apple keeps trying, and may give some extra days.
    var cardFailed = false
    var extraDaysUntil: Date?
    /// The card failed and there are no extra days. iOS 27 then still names an end a month away, but that month was never paid.
    var isUnpaid = false

    /// The moment Plus stops. Nil when no end is known.
    var end: Date? {
        if isRefunded || isUnpaid { return .distantPast }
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
    static let maxDates = 20
    /// Goes up when the saved file changes shape. Then `init(from:)` brings older files up to date.
    /// 2: the next service and the facts about the car. 3: what stands on the photo.
    static let currentVersion = 3

    var version = currentVersion

    var hasPlus = false
    /// Set once Plus is known to stop, for example after canceling.
    var plusEnds: Date?
    var carName = ""
    var photos: [String] = []
    var photoWords = PhotoWords()
    var glow = Glow.pink
    var widgetGlow: [String: Glow] = [:]
    var clockStyle = ClockStyle.ring
    var dates: [CarDate] = []
    var service: ServiceNote?
    var facts = CarFacts()
    /// The drive or the parking spot of this moment. Kept in a file of its own, because widgets change it too.
    var live = Live()
    /// The last weather. Also in a file of its own, because the widget asks for it too.
    var weather: Forecast?

    /// The setup as it counts at a moment. Plus with an end date stops by itself, also in a widget while the app is closed.
    func counted(at date: Date) -> Setup {
        var setup = self
        if let plusEnds, plusEnds <= date { setup.hasPlus = false }
        return setup
    }

    // The rules for free and Plus live here, so the app and the widgets always agree.

    var shownPhotos: [String] { hasPlus ? photos : Array(photos.prefix(1)) }
    var shownDates: [CarDate] { hasPlus ? dates : Array(dates.prefix(1)) }
    var canAddDate: Bool { dates.count < (hasPlus ? Self.maxDates : 1) }
    var shownClockStyle: ClockStyle { hasPlus ? clockStyle : .ring }

    func glow(for kind: WidgetKindID) -> Glow {
        guard hasPlus else { return glow }
        if let own = widgetGlow[kind.rawValue] { return own }
        switch kind {
        case .dates, .weather: return .sky
        case .drive: return .mint
        case .parking, .service: return .orange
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
        case .dates: shownDates.isEmpty
        case .weather: weather == nil
        case .service: service == nil && facts.isEmpty
        case .photo, .clock, .drive, .parking: false
        }
    }

    /// The date the widget shows. Something that comes back stays first until it is done. A trip makes way once it is over.
    func nextDate(at now: Date, calendar: Calendar = .here) -> CarDate? {
        let today = calendar.startOfDay(for: now)
        func start(_ date: CarDate) -> Date { date.day.date(calendar: calendar) }
        let open = shownDates.filter { $0.repeats != .never || start($0) >= today }
        return open.min { start($0) < start($1) } ?? shownDates.max { start($0) < start($1) }
    }

    /// Adds a date, or saves a changed one in its place.
    mutating func keep(_ date: CarDate) {
        if let place = dates.firstIndex(where: { $0.id == date.id }) { dates[place] = date } else if canAddDate { dates.append(date) }
    }
    /// Moves a date to its next time, or takes it off the list when it does not come back.
    mutating func finish(_ id: UUID, at now: Date = .now, calendar: Calendar = .here) {
        guard let place = dates.firstIndex(where: { $0.id == id }) else { return }
        if let next = dates[place].next(after: now, calendar: calendar) { dates[place] = next } else { dates.remove(at: place) }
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
        case version, hasPlus, plusEnds, carName, photos, photoWords, glow, widgetGlow, clockStyle, dates, service, facts
    }

    /// Reads each part by itself, so one damaged or missing part never costs the person the rest.
    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        func read<Value: Decodable>(_ key: CodingKeys) -> Value? { try? values.decodeIfPresent(Value.self, forKey: key) }
        self.init()
        // Version 1 had no service and no facts. They start empty. Before version 3 nothing stood on the photo, now all of it starts on.
        hasPlus = read(.hasPlus) ?? hasPlus
        plusEnds = read(.plusEnds)
        carName = read(.carName) ?? carName
        photos = read(.photos) ?? photos
        photoWords = read(.photoWords) ?? photoWords
        glow = read(.glow) ?? glow
        widgetGlow = read(.widgetGlow) ?? widgetGlow
        clockStyle = read(.clockStyle) ?? clockStyle
        dates = (read(.dates) as [Readable<CarDate>]?)?.compactMap(\.value) ?? dates
        service = read(.service)
        facts = read(.facts) ?? facts
    }
}

/// One item of a list. A damaged one is left out instead of taking the whole list with it.
private struct Readable<Value: Decodable>: Decodable {
    let value: Value?
    init(from decoder: Decoder) throws { value = try? Value(from: decoder) }
}

/// The next service, like the sticker a garage leaves on the windshield.
struct ServiceNote: Codable, Equatable {
    var title = ""
    var mileage: Int?
    var inKilometers = false
    var day: Day?

    var isEmpty: Bool { mileage == nil && day == nil }
    var unit: String { inKilometers ? localized("km") : localized("mi") }

    /// What someone typed, in whatever numerals their keyboard has. Seven digits are enough for any car.
    static func mileage(from text: String) -> Int? {
        let numbers = text.compactMap(\.wholeNumberValue).prefix(7)
        return numbers.isEmpty ? nil : numbers.reduce(0) { $0 * 10 + $1 }
    }
}

/// What people look up at a gas pump or in front of a low garage.
struct CarFacts: Codable, Equatable {
    var front = "", rear = "", fuel = "", height = ""

    var isEmpty: Bool { rows.isEmpty }
    /// Only what was filled in.
    var rows: [(name: String, value: String)] {
        let all: [(name: String, value: String)] = [
            (localized("Front"), front), (localized("Rear"), rear), (localized("Fuel"), fuel), (localized("Height"), height),
        ]
        return all.filter { !$0.value.isEmpty }
    }
}

/// The weather for the next hours, as Apple Weather gave it.
struct Forecast: Codable, Equatable {
    enum Sky: String, Codable, CaseIterable {
        case clear, clouds, fog, rain, snow, storm

        var isWet: Bool { self == .rain || self == .snow || self == .storm }
        var title: String {
            switch self {
            case .clear: localized("Clear")
            case .clouds: localized("Cloudy")
            case .fog: localized("Fog")
            case .rain: localized("Rain")
            case .snow: localized("Snow")
            case .storm: localized("Storm")
            }
        }
    }
    struct Hour: Codable, Equatable {
        var start: Date
        var celsius: Double
        var sky: Sky
    }

    /// Apple is asked again after this. The free number of questions is shared by everyone who uses the app.
    static let fresh: TimeInterval = 3 * 3600
    /// A drive to other weather is worth asking sooner.
    static let far = 40_000.0, soonest: TimeInterval = 3600

    var checked: Date
    var latitude = 0.0, longitude = 0.0
    var hours: [Hour]

    /// Nil once the known hours are over. Old weather is never shown as if it were new.
    func hour(at now: Date) -> Hour? {
        hours.last { $0.start <= now }.flatMap { now.timeIntervalSince($0.start) < 3600 ? $0 : nil }
    }

    /// What it is now and when that changes: “Snow until 11 AM”, “Rain at 3 PM”, “Clear”.
    func words(at now: Date, locale: Locale = .current, zone: TimeZone = .current) -> String? {
        guard let current = self.hour(at: now) else { return nil }
        func hour(_ date: Date) -> String {
            var style = Date.FormatStyle.dateTime.hour().locale(locale)
            style.timeZone = zone
            let short = date.formatted(style)
            // “Rain until 20” says too little, so a bare number gets its minutes: 20:00.
            return short.allSatisfy(\.isNumber) ? date.formatted(style.minute()) : short
        }
        let coming = hours.filter { $0.start > now && $0.start.timeIntervalSince(now) <= 12 * 3600 }
        if current.sky.isWet {
            guard let dry = coming.first(where: { $0.sky != current.sky }) else { return current.sky.title }
            return String(format: localized("%@ until %@"), current.sky.title, hour(dry.start))
        }
        guard let wet = coming.first(where: \.sky.isWet) else { return current.sky.title }
        return String(format: localized("%@ at %@"), wet.sky.title, hour(wet.start))
    }

    func isOld(at now: Date, metersAway: Double) -> Bool {
        let age = now.timeIntervalSince(checked)
        return age < 0 || age >= Self.fresh || (metersAway > Self.far && age >= Self.soonest)
    }
}

/// What is going on right now: a drive or a parked car, never both.
struct Live: Codable, Equatable {
    /// Drivers are told to rest after two hours.
    static let untilBreak: TimeInterval = 2 * 3600
    /// After this someone forgot to stop it, or to take the ticket out.
    static let forgotten: TimeInterval = 12 * 3600

    /// A stop shorter than this is part of the same drive. CarPlay sometimes loses the iPhone for a moment.
    static let sameDrive: TimeInterval = 10 * 60

    var driveStart: Date?
    /// Set once the drive is over. The start stays, in case it goes on.
    var driveEnd: Date?
    var spot = ""
    var meterStart: Date?
    var meterEnds: Date?

    /// Starts a drive, or goes on with the one from a moment ago, so a short gap does not hide that it is time for a break.
    mutating func startDrive(at now: Date) {
        self = Live(driveStart: goesOn(at: now) ? driveStart : now)
    }
    mutating func stopDrive(at now: Date) {
        if driven(at: now) != nil { driveEnd = now }
    }
    private func goesOn(at now: Date) -> Bool {
        guard let driveStart, (0..<Self.forgotten).contains(now.timeIntervalSince(driveStart)) else { return false }
        if let driveEnd { return (0..<Self.sameDrive).contains(now.timeIntervalSince(driveEnd)) }
        // Started twice without a stop. After more than two hours someone forgot to stop the last one.
        return now.timeIntervalSince(driveStart) < Self.untilBreak
    }
    mutating func park(at spot: String, from now: Date, until ends: Date?) {
        self = Live(spot: spot, meterStart: ends == nil ? nil : now, meterEnds: ends)
    }
    mutating func leaveSpot() { (spot, meterStart, meterEnds) = ("", nil, nil) }

    /// How long the drive has lasted. Nil when nobody is driving.
    func driven(at now: Date) -> TimeInterval? {
        guard let driveStart, driveEnd == nil else { return nil }
        let time = now.timeIntervalSince(driveStart)
        return (0..<Self.forgotten).contains(time) ? time : nil
    }
    /// The end of the time on the meter. Nil without a meter, and long after it ran out.
    func meter(at now: Date) -> Date? { meterEnds.flatMap { now.timeIntervalSince($0) < Self.forgotten ? $0 : nil } }
    /// Whole minutes left on the meter, never too many shown as gone. 0 once the time is up.
    func minutesLeft(at now: Date) -> Int? { meter(at: now).map { max(0, Int(($0.timeIntervalSince(now) / 60).rounded(.up))) } }
    /// How much of the paid time is left, from 1 down to 0.
    func meterLeft(at now: Date) -> Double {
        guard let meterStart, let ends = meter(at: now), ends > meterStart else { return 0 }
        return max(0, min(1, ends.timeIntervalSince(now) / ends.timeIntervalSince(meterStart)))
    }
    func isParked(at now: Date) -> Bool { !spot.isEmpty || meter(at: now) != nil }

    /// When a widget that counts minutes has to change: every minute for two hours, and at the moment it is over.
    fileprivate func minutes(from now: Date, start: Date, until end: Date) -> [Date] {
        let past = (now.timeIntervalSince(start) / 60).rounded(.down)
        let steps = (1...120).map { start.addingTimeInterval((past + Double($0)) * 60) }.filter { $0 < end }
        return [now] + steps + (steps.count < 120 ? [end] : [])
    }
}

extension Live {
    private enum CodingKeys: String, CodingKey { case driveStart, driveEnd, spot, meterStart, meterEnds }

    /// Reads each part by itself, like `Setup`.
    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        self.init()
        driveStart = try? values.decodeIfPresent(Date.self, forKey: .driveStart)
        driveEnd = try? values.decodeIfPresent(Date.self, forKey: .driveEnd)
        spot = (try? values.decodeIfPresent(String.self, forKey: .spot)) ?? ""
        meterStart = try? values.decodeIfPresent(Date.self, forKey: .meterStart)
        meterEnds = try? values.decodeIfPresent(Date.self, forKey: .meterEnds)
    }
}

/// A day to remember for the car, such as the next registration.
struct CarDate: Codable, Equatable, Identifiable {
    enum Repeats: String, Codable, CaseIterable, Identifiable {
        case never, halfYear, year, twoYears

        var id: String { rawValue }
        var title: String {
            switch self {
            case .never: localized("Never")
            case .halfYear: localized("Every 6 months")
            case .year: localized("Every year")
            case .twoYears: localized("Every 2 years")
            }
        }
        var months: Int? {
            switch self {
            case .never: nil
            case .halfYear: 6
            case .year: 12
            case .twoYears: 24
            }
        }
    }

    var id = UUID()
    var title: String
    var day: Day
    var repeats = Repeats.never

    /// The next time after this one that is still ahead. Nil when it does not come back.
    func next(after now: Date, calendar: Calendar = .here) -> CarDate? {
        guard let months = repeats.months else { return nil }
        let first = day.date(calendar: calendar)
        // Always counted from the first day, so January 31 does not slowly move to the 28th.
        for times in 1...1200 {
            guard let date = calendar.date(byAdding: .month, value: months * times, to: first) else { return nil }
            if date > now {
                var next = self
                next.day = Day(date, calendar: calendar)
                return next
            }
        }
        return nil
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

/// What the Dates widget says on a given day.
struct CountdownText: Equatable {
    let big: String
    let small: String
    let progress: Double

    /// Whole days from one to the other, whatever the time of day. Below zero when the day has passed.
    static func days(to target: Date, now: Date, calendar: Calendar = .here) -> Int {
        calendar.dateComponents([.day], from: calendar.startOfDay(for: now), to: calendar.startOfDay(for: target)).day ?? 0
    }

    /// Something that has to be done is late once its day has passed. A trip is simply over.
    init(to target: Date, now: Date, mustBeDone: Bool = false, calendar: Calendar = .here) {
        let days = Self.days(to: target, now: now, calendar: calendar)
        switch days {
        case 0: (big, small) = (localized("Today"), "")
        case 1: (big, small) = (digits(1), localized("day to"))
        case 2...: (big, small) = (digits(days), localized("days to", after: days))
        case -1: (big, small) = (digits(1), mustBeDone ? localized("day late") : localized("day since"))
        default: (big, small) = (digits(-days), mustBeDone ? localized("days late", after: -days) : localized("days since", after: -days))
        }
        // The ring fills over the last 30 days.
        progress = days <= 0 ? 1 : max(0.04, 1 - Double(min(days, 30)) / 30)
    }
}

/// The time without AM or PM, in the person's own 12 or 24 hour style: 9:41, 21:41.
func clockParts(_ date: Date, uses24Hours: Bool, calendar: Calendar = .current, locale: Locale = .current) -> (hour: String, minute: String) {
    let parts = calendar.dateComponents([.hour, .minute], from: date)
    let hour = parts.hour ?? 0
    return (uses24Hours ? digits(hour, atLeast: 2, locale: locale) : digits(hour % 12 == 0 ? 12 : hour % 12, locale: locale), digits(parts.minute ?? 0, atLeast: 2, locale: locale))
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
    /// The two colors of the band on the car card, dark enough for white letters.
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
            guard !setup.shownPhotos.isEmpty else { return ([now], nil) }
            if setup.photoWords.time {
                // Photos take turns and skies change on the hour, so every minute covers those too. An hour at a time, because each step holds a picture.
                let minute = calendar.dateInterval(of: .minute, for: now)?.start ?? now
                let dates = [now] + (1...60).map { minute.addingTimeInterval(Double($0) * 60) }
                return (dates, dates.last)
            }
            let midnight = setup.photoWords.date ? calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: now)) : nil
            // A sky that follows the clock changes a few times a day.
            let skies = DayPart.changes(after: now, calendar: calendar)
            guard setup.shownPhotos.count > 1 else { return ([now] + Set(skies + [midnight].compactMap(\.self)).sorted(), skies.last) }
            // Same hour steps as Setup.photo(at:).
            let hour = (now.timeIntervalSinceReferenceDate / 3600).rounded(.down)
            let turns = (1...6).map { Date(timeIntervalSinceReferenceDate: (hour + Double($0)) * 3600) }
            let dates = [now] + Set(turns + (skies + [midnight].compactMap(\.self)).filter { $0 < turns[5] }).sorted()
            return (dates, dates.last)
        case .dates:
            guard !setup.shownDates.isEmpty else { return ([now], nil) }
            let midnight = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: now))
            return ([now], midnight)
        case .drive:
            guard let start = setup.live.driveStart, setup.live.driven(at: now) != nil else { return ([now], nil) }
            let dates = setup.live.minutes(from: now, start: start, until: start.addingTimeInterval(Live.forgotten))
            return (dates, dates.last)
        case .parking:
            guard let ends = setup.live.meter(at: now) else { return ([now], nil) }
            let forgotten = ends.addingTimeInterval(Live.forgotten)
            guard ends > now else { return ([now, forgotten], forgotten) }
            let dates = setup.live.minutes(from: now, start: ends.addingTimeInterval(-24 * 3600 * 7), until: ends)
            return (dates, dates.last)
        case .weather:
            // The next hours are known, so the widget goes on by itself when the phone has no connection.
            // One step more than there are hours, so old weather goes away.
            let known = setup.weather?.hours.map(\.start) ?? []
            let steps = (known + known.suffix(1).map { $0.addingTimeInterval(3600) }).filter { $0 > now }
            return ([now] + steps.prefix(7), now.addingTimeInterval(3600))
        case .service:
            return ([now], nil)
        }
    }
}
