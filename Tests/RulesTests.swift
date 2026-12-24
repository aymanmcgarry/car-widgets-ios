import XCTest
@testable import Carglance

/// These need no iPhone, so they also run on Linux after every change.
final class RulesTests: XCTestCase {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/Chicago")!
        return calendar
    }
    private func date(_ year: Int, _ month: Int, _ day: Int, _ hour: Int = 0, _ minute: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute))!
    }
    private func countdown(_ target: Date, _ now: Date) -> String {
        let text = CountdownText(to: target, now: now, calendar: calendar)
        return [text.big, text.small].filter { !$0.isEmpty }.joined(separator: " ")
    }

    func testCountdownCountsWholeDays() {
        // Late at night still counts as the same day, whatever time was picked.
        XCTAssertEqual(countdown(date(2027, 1, 5, 8), date(2026, 12, 24, 23, 59)), "12 days to")
        XCTAssertEqual(countdown(date(2027, 1, 5), date(2027, 1, 4, 23, 59)), "1 day to")
        XCTAssertEqual(countdown(date(2027, 1, 5), date(2027, 1, 5, 18)), "Today")
        XCTAssertEqual(countdown(date(2027, 1, 5), date(2027, 1, 6, 1)), "1 day since")
        XCTAssertEqual(countdown(date(2027, 1, 5), date(2027, 1, 15)), "10 days since")
        // The clocks change on March 14, 2027, so that day has 23 hours.
        XCTAssertEqual(countdown(date(2027, 3, 15), date(2027, 3, 13, 12)), "2 days to")
        // November 7 has 25 hours.
        XCTAssertEqual(countdown(date(2027, 11, 8), date(2027, 11, 6, 23)), "2 days to")
        XCTAssertEqual(countdown(date(2028, 3, 1), date(2028, 2, 28)), "2 days to")
        XCTAssertEqual(countdown(date(2027, 1, 1), date(2026, 12, 31, 23, 59)), "1 day to")
    }

    func testTheRingFillsOverTheLastThirtyDays() {
        func progress(_ days: Int) -> Double {
            CountdownText(to: date(2027, 1, 31), now: date(2027, 1, 31 - days), calendar: calendar).progress
        }
        XCTAssertEqual(progress(0), 1)
        XCTAssertEqual(progress(15), 0.5, accuracy: 0.001)
        XCTAssertEqual(CountdownText(to: date(2028, 1, 1), now: date(2027, 1, 1), calendar: calendar).progress, 0.04)
    }

    func testTheDayStaysTheSameWhenTraveling() {
        let picked = Day(date(2027, 1, 5, 20), calendar: calendar)
        for zone in ["Asia/Tokyo", "Pacific/Honolulu", "Pacific/Kiritimati", "Europe/London"] {
            var there = calendar
            there.timeZone = TimeZone(identifier: zone)!
            XCTAssertEqual(Day(picked.date(calendar: there), calendar: there), picked, zone)
            let now = there.date(from: DateComponents(year: 2027, month: 1, day: 4, hour: 23))!
            XCTAssertEqual(CountdownText(to: picked.date(calendar: there), now: now, calendar: there).big, "1", zone)
        }
        XCTAssertEqual(Calendar.here.identifier, .gregorian)
    }

    func testFreeKeepsOnePhotoRingAndOneColor() {
        var setup = Setup()
        setup.photos = ["a", "b"]
        setup.clockStyle = .dial
        setup.glow = .orange
        setup.widgetGlow = ["clock": .mint]
        XCTAssertEqual(setup.shownPhotos, ["a"])
        XCTAssertEqual(setup.shownClockStyle, .ring)
        XCTAssertEqual(setup.glow(for: .clock), .orange)
        XCTAssertTrue(setup.isLocked(.countdown) && setup.isLocked(.name))
        XCTAssertFalse(setup.isLocked(.photo) || setup.isLocked(.clock))

        setup.hasPlus = true
        XCTAssertEqual(setup.shownPhotos, ["a", "b"])
        XCTAssertEqual(setup.shownClockStyle, .dial)
        XCTAssertEqual(setup.glow(for: .clock), .mint)
        XCTAssertFalse(setup.isLocked(.countdown))
    }

    func testPhotosTakeTurnsAndMatchTheWidgetUpdates() {
        var setup = Setup(hasPlus: true)
        setup.photos = ["a", "b", "c"]
        let start = date(2026, 12, 24, 9, 40)
        let (dates, next) = WidgetKindID.photo.updates(from: start, setup: setup, calendar: calendar)
        XCTAssertEqual(next, dates.last)
        let shown = dates.compactMap(setup.photo(at:))
        XCTAssertEqual(shown.count, dates.count)
        XCTAssertTrue(zip(shown, shown.dropFirst()).allSatisfy { $0 != $1 })
        XCTAssertNil(Setup().photo(at: start))
    }

    // MARK: The plan

    func testPlusFollowsWhatAppleSays() {
        let now = date(2027, 1, 20), paid = date(2027, 2, 1), over = date(2027, 1, 10)
        func after(_ news: PlanNews) -> Setup {
            var setup = Setup(hasPlus: true)
            news.apply(to: &setup, now: now)
            return setup
        }
        XCTAssertTrue(after(PlanNews(paidUntil: paid)).hasPlus)
        XCTAssertNil(after(PlanNews(paidUntil: paid)).plusEnds)
        // Offline past the renewal day: no bad news, so it stays on.
        XCTAssertTrue(after(PlanNews(paidUntil: over)).hasPlus)
        // Canceled, but paid until February 1.
        XCTAssertTrue(after(PlanNews(paidUntil: paid, renews: false)).hasPlus)
        XCTAssertEqual(after(PlanNews(paidUntil: paid, renews: false)).plusEnds, paid)
        XCTAssertFalse(after(PlanNews(paidUntil: over, renews: false)).hasPlus)
        XCTAssertFalse(after(PlanNews(paidUntil: paid, isRefunded: true)).hasPlus)
        // The card failed: Plus stays on during Apple's extra days, not after.
        XCTAssertFalse(after(PlanNews(paidUntil: over, cardFailed: true)).hasPlus)
        XCTAssertTrue(after(PlanNews(paidUntil: over, cardFailed: true, extraDaysUntil: paid)).hasPlus)
        XCTAssertFalse(after(PlanNews(paidUntil: over, cardFailed: true, extraDaysUntil: over)).hasPlus)
    }

    func testWidgetsGoBackToFreeWhenPlusEnds() {
        var setup = Setup(hasPlus: true, plusEnds: date(2027, 2, 1), photos: ["a", "b"], clockStyle: .flip)
        setup.countdownDate = date(2027, 5, 1)
        let before = date(2027, 1, 31, 23, 30), after = date(2027, 2, 1)
        XCTAssertEqual(setup.counted(at: before).shownPhotos, ["a", "b"])
        let free = setup.counted(at: after)
        XCTAssertEqual(free.shownPhotos, ["a"])
        XCTAssertEqual(free.shownClockStyle, .ring)
        XCTAssertTrue(free.isLocked(.countdown) && free.isLocked(.name))
        XCTAssertEqual(free.photos, ["a", "b"], "Nothing is deleted")
        XCTAssertEqual(free.clockStyle, .flip)
        // Every widget redraws at that moment, also with the app closed.
        for kind in WidgetKindID.allCases {
            XCTAssertTrue(kind.updates(from: before, setup: setup, calendar: calendar).dates.contains(after), kind.rawValue)
        }
    }

    // MARK: Something new every month

    func testEveryMonthBringsASceneAndAClock() {
        XCTAssertGreaterThanOrEqual(Drop.all.count, 6)
        for (earlier, later) in zip(Drop.all, Drop.all.dropFirst()) {
            let next = calendar.date(byAdding: .month, value: 1, to: earlier.month.date(calendar: calendar))!
            XCTAssertEqual(Day(next, calendar: calendar), later.month)
        }
        XCTAssertEqual(Set(Drop.all.map(\.scene)).union([.night]), Set(Backdrop.allCases))
        XCTAssertEqual(Set(Drop.all.map(\.clock)).union([.ring, .dial, .digits, .bar, .date]), Set(ClockStyle.allCases))
        XCTAssertTrue(Drop.all.allSatisfy { $0.scene.needsPlus && $0.clock.needsPlus })
    }

    func testNewThingsArriveOnTheFirst() {
        XCTAssertNil(Drop.newest(at: date(2026, 12, 31, 23, 59), calendar: calendar))
        XCTAssertEqual(Drop.newest(at: date(2027, 1, 1), calendar: calendar)?.scene, .aurora)
        XCTAssertEqual(Drop.newest(at: date(2027, 2, 28, 23, 59), calendar: calendar)?.clock, .flip)
        XCTAssertEqual(Drop.coming(at: date(2027, 3, 2), calendar: calendar).map(\.scene), [.dusk, .coast, .tunnel])
        // Later on, everything stays available.
        XCTAssertEqual(Drop.newest(at: date(2030, 1, 1), calendar: calendar), Drop.all.last)
        XCTAssertTrue(Drop.coming(at: date(2030, 1, 1), calendar: calendar).isEmpty)
    }

    func testTheTimeInWords() {
        func words(_ hour: Int, _ minute: Int) -> String { clockWords(date(2027, 4, 2, hour, minute), calendar: calendar).joined(separator: " ") }
        XCTAssertEqual(words(9, 41), "nine forty one")
        XCTAssertEqual(words(0, 0), "twelve o’clock")
        XCTAssertEqual(words(13, 5), "one oh five")
        XCTAssertEqual(words(23, 13), "eleven thirteen")
        XCTAssertEqual(words(12, 30), "twelve thirty")
    }

    func testClockUpdatesOnTheMinute() {
        let (dates, _) = WidgetKindID.clock.updates(from: date(2026, 12, 24, 9, 40).addingTimeInterval(25), setup: Setup(), calendar: calendar)
        XCTAssertEqual(dates[1], date(2026, 12, 24, 9, 41))
        XCTAssertEqual(dates.last, date(2026, 12, 24, 11, 40))
    }

    func testClockFollowsTheTimeStyle() {
        func time(_ hour: Int, _ minute: Int, _ uses24Hours: Bool) -> String {
            let parts = clockParts(date(2026, 12, 24, hour, minute), uses24Hours: uses24Hours, calendar: calendar)
            return "\(parts.hour):\(parts.minute)"
        }
        XCTAssertEqual(time(9, 41, false), "9:41")
        XCTAssertEqual(time(0, 5, false), "12:05")
        XCTAssertEqual(time(21, 41, false), "9:41")
        XCTAssertEqual(time(21, 41, true), "21:41")
        XCTAssertEqual(time(9, 5, true), "09:05")
        for (place, expected) in ["en_US": false, "en_GB": true, "de_DE": true, "fr_FR": true, "zh_TW": false, "ko_KR": false] {
            XCTAssertEqual(uses24Hours(Locale(identifier: place)), expected, place)
        }
    }

    func testCountdownUpdatesAtMidnight() {
        var setup = Setup(hasPlus: true)
        setup.countdownDate = date(2027, 1, 5)
        XCTAssertEqual(WidgetKindID.countdown.updates(from: date(2026, 12, 24, 9), setup: setup, calendar: calendar).next, date(2026, 12, 25))
    }

    /// The file as version 1.0 writes it. Later versions must keep reading it.
    func testVersionOneFileOpens() throws {
        let file = #"{"hasPlus":true,"carName":"Midnight","photos":["a","b"],"glow":"mint","widgetGlow":{"name":"sky"},"clockStyle":"bar","countdownTitle":"Road trip","countdownDay":{"year":2027,"month":1,"day":5},"plusEnds":820000000}"#
        let setup = try JSONDecoder().decode(Setup.self, from: Data(file.utf8))
        XCTAssertEqual(setup.photos, ["a", "b"])
        XCTAssertEqual(setup.carName, "Midnight")
        XCTAssertEqual(setup.glow(for: .name), .sky)
        XCTAssertEqual(setup.shownClockStyle, .bar)
        XCTAssertEqual(setup.countdownDate.map { Day($0).day }, 5)
    }

    func testOneDamagedPartDoesNotCostTheRest() throws {
        let file = #"{"hasPlus":true,"carName":"Midnight","photos":["a"],"glow":"no such color","clockStyle":7}"#
        let setup = try JSONDecoder().decode(Setup.self, from: Data(file.utf8))
        XCTAssertEqual(setup.carName, "Midnight")
        XCTAssertEqual(setup.photos, ["a"])
        XCTAssertEqual(setup.glow, .pink)
        XCTAssertEqual(setup.clockStyle, .ring)
    }
}
