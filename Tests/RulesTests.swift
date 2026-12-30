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

    func testTheWidgetShowsWhatIsDueNext() {
        func on(_ month: Int, _ day: Int) -> Day { Day(year: 2027, month: month, day: day) }
        var setup = Setup(hasPlus: true)
        XCTAssertNil(setup.nextDate(at: date(2027, 1, 1), calendar: calendar))
        setup.dates = [CarDate(title: "Trip", day: on(2, 1)), CarDate(title: "Oil", day: on(3, 1), repeats: .halfYear), CarDate(title: "Insurance", day: on(6, 1), repeats: .year)]
        func shown(_ month: Int, _ day: Int) -> String? { setup.nextDate(at: date(2027, month, day, 15), calendar: calendar)?.title }
        XCTAssertEqual(shown(1, 10), "Trip")
        XCTAssertEqual(shown(2, 1), "Trip", "All day long")
        XCTAssertEqual(shown(2, 2), "Oil", "A trip makes way once it is over")
        XCTAssertEqual(shown(4, 20), "Oil", "An oil change stays until it is done")
        let oil = setup.dates[1]
        XCTAssertEqual(CountdownText(to: oil.day.date(calendar: calendar), now: date(2027, 3, 4), mustBeDone: true, calendar: calendar).small, "days late")
        setup.finish(oil.id, at: date(2027, 4, 20), calendar: calendar)
        XCTAssertEqual(setup.dates[1].day, on(9, 1))
        XCTAssertEqual(shown(4, 20), "Insurance")
        setup.dates = [CarDate(title: "Trip", day: on(2, 1))]
        XCTAssertEqual(shown(2, 9), "Trip", "With nothing else it counts the days since")
    }

    func testDoneMovesADateToItsNextTime() {
        func next(_ day: Day, _ repeats: CarDate.Repeats, _ now: Date) -> Day? { CarDate(title: "x", day: day, repeats: repeats).next(after: now, calendar: calendar)?.day }
        let start = Day(year: 2027, month: 1, day: 31)
        XCTAssertEqual(next(start, .halfYear, date(2027, 1, 20)), Day(year: 2027, month: 7, day: 31), "Done early")
        XCTAssertEqual(next(start, .year, date(2027, 1, 31, 12)), Day(year: 2028, month: 1, day: 31))
        XCTAssertEqual(next(start, .halfYear, date(2028, 3, 1)), Day(year: 2028, month: 7, day: 31), "Skips the times that have passed")
        XCTAssertNil(next(start, .never, date(2027, 2, 1)))
        XCTAssertEqual(next(Day(year: 2028, month: 2, day: 29), .year, date(2028, 3, 1)), Day(year: 2029, month: 2, day: 28))
        XCTAssertEqual(next(Day(year: 2027, month: 5, day: 1), .twoYears, date(2027, 5, 2)), Day(year: 2029, month: 5, day: 1))
        var setup = Setup(dates: [CarDate(title: "Trip", day: start)])
        setup.finish(setup.dates[0].id, at: date(2027, 2, 1), calendar: calendar)
        XCTAssertTrue(setup.dates.isEmpty)
    }

    func testOneDateIsFreeAndPlusKeepsTwenty() {
        var setup = Setup()
        func add(_ title: String) { setup.keep(CarDate(title: title, day: Day(year: 2027, month: 5, day: 1))) }
        add("a"); add("b")
        XCTAssertEqual(setup.dates.map(\.title), ["a"])
        setup.dates[0].title = "changed"
        setup.keep(setup.dates[0])
        XCTAssertEqual(setup.dates.map(\.title), ["changed"], "Changing it stays free")
        setup.hasPlus = true
        for number in 0..<30 { add("\(number)") }
        XCTAssertEqual(setup.shownDates.count, 20)
        setup.hasPlus = false
        XCTAssertEqual(setup.shownDates.map(\.title), ["changed"])
        XCTAssertFalse(setup.canAddDate)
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
        XCTAssertTrue(setup.isLocked(.service))
        XCTAssertEqual(WidgetKindID.allCases.filter { !setup.isLocked($0) }, [.photo, .clock, .dates, .drive, .parking])

        setup.hasPlus = true
        XCTAssertEqual(setup.shownPhotos, ["a", "b"])
        XCTAssertEqual(setup.shownClockStyle, .dial)
        XCTAssertEqual(setup.glow(for: .clock), .mint)
        XCTAssertFalse(WidgetKindID.allCases.contains(where: setup.isLocked))
    }

    // MARK: On the road

    func testADriveCountsUpToTheBreak() {
        let start = date(2026, 12, 28, 9, 40).addingTimeInterval(20)
        var setup = Setup()
        XCTAssertNil(setup.live.driven(at: start))
        XCTAssertEqual(WidgetKindID.drive.updates(from: start, setup: setup, calendar: calendar).dates, [start], "Nothing to count yet")
        setup.live.park(at: "C12", from: start, until: start.addingTimeInterval(600))
        setup.live.startDrive(at: start)
        XCTAssertFalse(setup.live.isParked(at: start), "Driving off ends the parking")
        XCTAssertEqual(setup.live.driven(at: start.addingTimeInterval(65 * 60)), 65 * 60)
        XCTAssertNil(setup.live.driven(at: start.addingTimeInterval(-60)), "The clock was set back")
        // It changes on its own minutes, so 2 hours show exactly 2 hours after the start.
        let now = start.addingTimeInterval(90)
        let (dates, next) = WidgetKindID.drive.updates(from: now, setup: setup, calendar: calendar)
        XCTAssertEqual(dates[0], now)
        XCTAssertEqual(dates[1], start.addingTimeInterval(120))
        XCTAssertTrue(dates.contains(start.addingTimeInterval(Live.untilBreak)))
        XCTAssertEqual(dates.count, 121)
        XCTAssertEqual(next, dates.last)
        // Someone forgot to stop it: after 12 hours it is ready for the next drive.
        let late = start.addingTimeInterval(Live.forgotten - 90)
        XCTAssertEqual(WidgetKindID.drive.updates(from: late, setup: setup, calendar: calendar).dates.last, start.addingTimeInterval(Live.forgotten))
        XCTAssertNil(setup.live.driven(at: start.addingTimeInterval(Live.forgotten)))
        setup.live.stopDrive(at: start.addingTimeInterval(600))
        XCTAssertNil(setup.live.driven(at: start.addingTimeInterval(600)))
        XCTAssertEqual(WidgetKindID.drive.updates(from: start.addingTimeInterval(600), setup: setup, calendar: calendar).dates.count, 1, "Nothing counts any more")
    }

    /// CarPlay can lose the iPhone for a moment. A driver after 1 hour 55 minutes still has to hear of the break.
    func testAShortStopIsPartOfTheSameDrive() {
        let start = date(2026, 12, 28, 9, 40)
        func after(_ minutes: Double) -> Date { start.addingTimeInterval(minutes * 60) }
        var live = Live()
        live.startDrive(at: start)
        live.startDrive(at: after(30))
        XCTAssertEqual(live.driven(at: after(30)), 30 * 60, "Started twice")
        live.stopDrive(at: after(115))
        live.stopDrive(at: after(120))
        live.startDrive(at: after(124))
        XCTAssertEqual(live.driven(at: after(124)), 124 * 60, "Nine minutes later it goes on")
        live.stopDrive(at: after(130))
        live.startDrive(at: after(140))
        XCTAssertEqual(live.driven(at: after(140)), 0, "Ten minutes later it is a new one")
        live.startDrive(at: after(140 + 119))
        XCTAssertEqual(live.driven(at: after(140 + 119)), 119 * 60)
        live.startDrive(at: after(140 + 120))
        XCTAssertEqual(live.driven(at: after(140 + 120)), 0, "The last one was never stopped")
        live.stopDrive(at: after(270))
        live.park(at: "", from: after(271), until: after(300))
        live.startDrive(at: after(272))
        XCTAssertEqual(live.driven(at: after(272)), 0, "Parking is a real stop")
        live.stopDrive(at: after(280))
        live.startDrive(at: after(275))
        XCTAssertEqual(live.driven(at: after(275)), 0, "The clock was set back")
        var idle = Live()
        idle.stopDrive(at: start)
        XCTAssertEqual(idle, Live(), "Nothing to stop")
        // What is saved keeps the stop, and a file from before it is still read.
        live.stopDrive(at: after(285))
        XCTAssertEqual(try JSONDecoder().decode(Live.self, from: JSONEncoder().encode(live)), live)
        XCTAssertNotNil(try JSONDecoder().decode(Live.self, from: Data(#"{"driveStart":800000000}"#.utf8)).driveStart)
    }

    func testTheMeterCountsDown() {
        let start = date(2026, 12, 28, 9, 40).addingTimeInterval(20), ends = start.addingTimeInterval(3600)
        var setup = Setup()
        setup.live.startDrive(at: start)
        setup.live.park(at: "C12", from: start, until: ends)
        XCTAssertNil(setup.live.driven(at: start), "Parking ends the drive")
        func left(_ seconds: TimeInterval) -> Int? { setup.live.minutesLeft(at: start.addingTimeInterval(seconds)) }
        XCTAssertEqual([left(0), left(1), left(60), left(3599), left(3600), left(7200)], [60, 60, 59, 1, 0, 0])
        XCTAssertEqual(setup.live.meterLeft(at: start.addingTimeInterval(900)), 0.75, accuracy: 0.001)
        XCTAssertEqual(setup.live.meterLeft(at: ends.addingTimeInterval(60)), 0)
        let now = start.addingTimeInterval(30)
        let (dates, next) = WidgetKindID.parking.updates(from: now, setup: setup, calendar: calendar)
        XCTAssertEqual(dates.dropFirst().compactMap(setup.live.minutesLeft(at:)), Array((0...59).reversed()), "Every minute shows once")
        XCTAssertEqual(next, ends)
        XCTAssertEqual(WidgetKindID.parking.updates(from: ends, setup: setup, calendar: calendar).next, ends.addingTimeInterval(Live.forgotten))
        // Long after it ran out only the spot is left, until they drive off.
        let later = ends.addingTimeInterval(Live.forgotten)
        XCTAssertNil(setup.live.minutesLeft(at: later))
        XCTAssertTrue(setup.live.isParked(at: later))
        setup.live.park(at: "", from: start, until: ends)
        XCTAssertFalse(setup.live.isParked(at: later))
        setup.live.park(at: "C12", from: start, until: nil)
        XCTAssertNil(setup.live.minutesLeft(at: start))
        XCTAssertTrue(setup.live.isParked(at: later))
        setup.live.leaveSpot()
        XCTAssertEqual(setup.live, Live())
    }

    func testServiceAndFactsShowWhatWasTyped() {
        XCTAssertEqual(ServiceNote.mileage(from: "62,500 mi"), 62_500)
        XCTAssertEqual(ServiceNote.mileage(from: "٦٢٥٠٠"), 62_500, "Arabic numerals")
        XCTAssertEqual(ServiceNote.mileage(from: "123456789"), 1_234_567)
        XCTAssertNil(ServiceNote.mileage(from: "soon"))
        XCTAssertTrue(ServiceNote(title: "Oil").isEmpty, "A title alone says nothing")
        XCTAssertFalse(ServiceNote(day: Day(year: 2027, month: 3, day: 5)).isEmpty)
        var setup = Setup(hasPlus: true)
        XCTAssertEqual(WidgetKindID.allCases.filter(setup.isUnset), [.dates, .weather, .service])
        setup.facts = CarFacts(front: "35 psi", height: "6 ft 8 in")
        XCTAssertEqual(setup.facts.rows.map(\.name), ["Front", "Height"])
        XCTAssertFalse(setup.isUnset(.service))
    }

    func testPhotosTakeTurnsAndMatchTheWidgetUpdates() {
        var setup = Setup(hasPlus: true)
        setup.photos = ["a", "b", "c"]
        setup.photoWords = PhotoWords(time: false, date: false)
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
        // No extra days: iOS 27 names an end a month away, but that month was never paid.
        XCTAssertFalse(after(PlanNews(paidUntil: paid, cardFailed: true, isUnpaid: true)).hasPlus)
    }

    func testWidgetsGoBackToFreeWhenPlusEnds() {
        var setup = Setup(hasPlus: true, plusEnds: date(2027, 2, 1), photos: ["a", "b"], clockStyle: .flip)
        setup.dates = [CarDate(title: "Trip", day: Day(year: 2027, month: 5, day: 1)), CarDate(title: "Insurance", day: Day(year: 2027, month: 4, day: 1), repeats: .year)]
        let before = date(2027, 1, 31, 23, 30), after = date(2027, 2, 1)
        XCTAssertEqual(setup.counted(at: before).shownPhotos, ["a", "b"])
        let free = setup.counted(at: after)
        XCTAssertEqual(free.shownPhotos, ["a"])
        XCTAssertEqual(free.shownClockStyle, .ring)
        XCTAssertTrue(free.isLocked(.service))
        XCTAssertEqual(setup.counted(at: before).nextDate(at: before, calendar: calendar)?.title, "Insurance")
        XCTAssertEqual(free.nextDate(at: after, calendar: calendar)?.title, "Trip")
        XCTAssertEqual(free.dates.count, 2, "Nothing is deleted")
        XCTAssertEqual(free.photos, ["a", "b"], "Nothing is deleted")
        XCTAssertEqual(free.clockStyle, .flip)
        // Every widget redraws at that moment, also with the app closed.
        for kind in WidgetKindID.allCases {
            XCTAssertTrue(kind.updates(from: before, setup: setup, calendar: calendar).dates.contains(after), kind.rawValue)
        }
    }

    /// The sky over the car: dawn, day, sunset, dusk and night, and the widget redraws at each change.
    func testTheSkyFollowsTheTimeOfDay() {
        let parts = (0..<24).map { DayPart(at: date(2026, 12, 24, $0), calendar: calendar) }
        XCTAssertEqual(parts, Array(repeating: .night, count: 5) + Array(repeating: .dawn, count: 3) + Array(repeating: .day, count: 9)
            + [.sunset, .sunset, .dusk, .dusk, .night, .night, .night])
        let now = date(2026, 12, 24, 18, 30)
        XCTAssertEqual(DayPart.changes(after: now, calendar: calendar),
                       [date(2026, 12, 24, 19), date(2026, 12, 24, 21), date(2026, 12, 25, 5), date(2026, 12, 25, 8), date(2026, 12, 25, 17)])
        var setup = Setup(photoWords: PhotoWords(time: false, date: false))
        XCTAssertEqual(WidgetKindID.photo.updates(from: now, setup: setup, calendar: calendar).dates, [now])
        setup.photos = ["a"]
        let (dates, next) = WidgetKindID.photo.updates(from: now, setup: setup, calendar: calendar)
        XCTAssertEqual(dates, [now] + DayPart.changes(after: now, calendar: calendar))
        XCTAssertEqual(next, dates.last)
        setup.hasPlus = true
        setup.photos = ["a", "b"]
        XCTAssertTrue(WidgetKindID.photo.updates(from: now, setup: setup, calendar: calendar).dates.contains(date(2026, 12, 24, 21)))
    }

    /// The time on the photo is right every minute, the date at midnight, and turns and skies still come on the hour.
    func testTheTimeAndDateOnThePhotoStayRight() {
        let now = date(2026, 12, 24, 23, 40).addingTimeInterval(25), midnight = date(2026, 12, 25)
        var setup = Setup(photos: ["a"])
        let (dates, next) = WidgetKindID.photo.updates(from: now, setup: setup, calendar: calendar)
        XCTAssertEqual(dates.count, 61)
        XCTAssertEqual(dates[1], date(2026, 12, 24, 23, 41))
        XCTAssertTrue(dates.contains(midnight))
        XCTAssertEqual(next, date(2026, 12, 25, 0, 40))
        setup.photoWords.time = false
        XCTAssertTrue(WidgetKindID.photo.updates(from: now, setup: setup, calendar: calendar).dates.contains(midnight))
        setup.photoWords.date = false
        XCTAssertFalse(WidgetKindID.photo.updates(from: now, setup: setup, calendar: calendar).dates.contains(midnight), "Nothing changes then")
    }

    func testTheRoadFitsTheWayTheCarStands() {
        XCTAssertEqual(CarView(width: 1839, height: 566), .side)
        XCTAssertEqual(CarView(width: 1500, height: 750), .front, "At an angle")
        XCTAssertEqual(CarView(width: 900, height: 700), .front)
    }

    /// Found on a real iPhone on Dec 30, 2026: the date ran into the roof of an SUV.
    func testNoCarRunsIntoTheWords() {
        let low = CarSpot(shape: 566 / 1839.0, ground: 0.775)
        XCTAssertEqual(low.width, 0.9, accuracy: 0.001, "A low car keeps its full size")
        XCTAssertEqual(low.ground, 0.775, "and its place")
        for shape in stride(from: 0.2, through: 2, by: 0.02) {
            for usual in [0.76, 0.775] {
                let spot = CarSpot(shape: shape, ground: usual)
                XCTAssertGreaterThanOrEqual(spot.ground - spot.height, CarSpot.endOfWords - 0.0001, "Height \(shape)")
                XCTAssertLessThanOrEqual(spot.width, 0.9001)
                XCTAssertLessThanOrEqual(spot.ground, 0.8301, "The name fits below")
                XCTAssertEqual(spot.height / spot.width, shape, accuracy: 0.0001, "Never squeezed")
            }
        }
        XCTAssertGreaterThan(CarSpot(shape: 0.55, ground: 0.775).width, 0.7, "An SUV stays large")
        let zoomed = CarSpot(shape: 0.55, ground: 0.775, zoom: 1.5)
        XCTAssertEqual(zoomed.width, CarSpot(shape: 0.55, ground: 0.775).width * 1.5, accuracy: 0.0001, "The person can still make it larger")
    }

    // MARK: The weather

    private func weather(_ skies: [Forecast.Sky], from start: Date) -> Forecast {
        Forecast(checked: start, hours: skies.enumerated().map { Forecast.Hour(start: start.addingTimeInterval(Double($0) * 3600), celsius: Double($0), sky: $1) })
    }

    func testTheWeatherSaysWhatChangesNext() {
        let nine = date(2026, 12, 30, 9), now = nine.addingTimeInterval(600)
        func words(_ skies: [Forecast.Sky], in place: String = "en_US") -> String? {
            weather(skies, from: nine).words(at: now, locale: Locale(identifier: place), zone: calendar.timeZone)?.replacingOccurrences(of: "\u{202F}", with: " ")
        }
        XCTAssertEqual(words([.snow, .snow, .clouds]), "Snow until 11 AM")
        XCTAssertEqual(words([.snow, .snow, .clouds], in: "en_GB"), "Snow until 11:00", "A bare 11 could be anything")
        XCTAssertEqual(words([.clear, .clouds, .clear, .clear, .clear, .clear, .rain]), "Rain at 3 PM")
        XCTAssertEqual(words([.rain, .rain]), "Rain")
        XCTAssertEqual(words([.rain, .snow]), "Rain until 10 AM")
        XCTAssertEqual(words([.clouds, .clear]), "Cloudy")
        XCTAssertEqual(words(Array(repeating: .clear, count: 14) + [.rain]), "Clear", "Tomorrow is too far away")
        XCTAssertNil(words([]))
    }

    func testOldWeatherIsNeverShown() {
        let nine = date(2026, 12, 30, 9), forecast = weather([.rain, .clear], from: nine)
        XCTAssertNil(forecast.hour(at: nine.addingTimeInterval(-1)))
        XCTAssertEqual(forecast.hour(at: nine)?.sky, .rain)
        XCTAssertEqual(forecast.hour(at: nine.addingTimeInterval(3600))?.sky, .clear)
        XCTAssertNil(forecast.hour(at: nine.addingTimeInterval(7200)))
        // The widget changes on every known hour and once more when they are over.
        var setup = Setup(hasPlus: true)
        let now = nine.addingTimeInterval(60)
        XCTAssertEqual(WidgetKindID.weather.updates(from: now, setup: setup, calendar: calendar).dates, [now])
        setup.weather = forecast
        let (dates, next) = WidgetKindID.weather.updates(from: now, setup: setup, calendar: calendar)
        XCTAssertEqual(dates, [now, nine.addingTimeInterval(3600), nine.addingTimeInterval(7200)])
        XCTAssertEqual(next, now.addingTimeInterval(3600))
    }

    func testAppleIsAskedOnlyNowAndThen() {
        let nine = date(2026, 12, 30, 9), forecast = weather([.clear], from: nine)
        func isOld(_ minutes: Double, _ meters: Double) -> Bool { forecast.isOld(at: nine.addingTimeInterval(minutes * 60), metersAway: meters) }
        XCTAssertFalse(isOld(179, 0))
        XCTAssertTrue(isOld(180, 0))
        XCTAssertFalse(isOld(59, 100_000), "Not on every kilometer of a trip")
        XCTAssertTrue(isOld(60, 100_000))
        XCTAssertFalse(isOld(60, 10_000))
        XCTAssertTrue(isOld(-5, 0), "The clock was set back")
    }

    // MARK: Something new every month

    /// Plus promises a scene and a clock style in every update. Nothing in the app is left out of the list, and nothing is announced that is not in it.
    func testTheListOfNewThingsIsWhatIsInTheApp() {
        XCTAssertEqual(Set(Drop.all.map(\.scene)).union(Backdrop.photos).union([.night, .sky]), Set(Backdrop.allCases))
        XCTAssertEqual(Set(Drop.all.map(\.clock)).union([.ring, .dial, .digits, .bar, .date]), Set(ClockStyle.allCases))
        XCTAssertEqual(Set(Drop.all.map(\.id)).count, Drop.all.count)
        XCTAssertEqual(Backdrop.allCases.filter { !$0.needsPlus }, [.night, .sky, .track, .desert, .garage], "Live sky and three places are free")
        XCTAssertEqual(Backdrop.photos.count, 15)
        XCTAssertTrue(Drop.all.allSatisfy { $0.scene.needsPlus && $0.clock.needsPlus })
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

    func testNumbersFollowThePlace() {
        XCTAssertEqual(digits(7, atLeast: 2, locale: Locale(identifier: "en_US")), "07")
        XCTAssertEqual(digits(1200, locale: Locale(identifier: "de_DE")), "1200")
        XCTAssertEqual(digits(12, locale: Locale(identifier: "ar_SA")), "١٢")
        XCTAssertEqual(digits(12, locale: Locale(identifier: "ar_AE")), "12")
    }

    func testCountdownUpdatesAtMidnight() {
        var setup = Setup(hasPlus: true)
        setup.dates = [CarDate(title: "Trip", day: Day(year: 2027, month: 1, day: 5))]
        XCTAssertEqual(WidgetKindID.dates.updates(from: date(2026, 12, 24, 9), setup: setup, calendar: calendar).next, date(2026, 12, 25))
    }

    /// The file as version 1.0 writes it. Later versions must keep reading it.
    func testVersionOneFileOpens() throws {
        let file = #"{"version":1,"hasPlus":true,"carName":"Midnight","photos":["a","b"],"glow":"mint","widgetGlow":{"clock":"sky"},"clockStyle":"bar","dates":[{"id":"6F1B2C3D-0000-4000-8000-000000000001","title":"Registration","day":{"year":2027,"month":1,"day":5},"repeats":"year"},{"title":7}],"plusEnds":820000000}"#
        let setup = try JSONDecoder().decode(Setup.self, from: Data(file.utf8))
        XCTAssertEqual(setup.photos, ["a", "b"])
        XCTAssertEqual(setup.carName, "Midnight")
        XCTAssertEqual(setup.glow(for: .clock), .sky)
        XCTAssertEqual(setup.shownClockStyle, .bar)
        XCTAssertEqual(setup.dates.map(\.title), ["Registration"], "A damaged date does not take the others with it")
        XCTAssertEqual(setup.dates.first?.day, Day(year: 2027, month: 1, day: 5))
        XCTAssertNil(setup.service, "Version 1 had none")
        XCTAssertTrue(setup.facts.isEmpty)
        let again = try JSONSerialization.jsonObject(with: JSONEncoder().encode(setup)) as? [String: Any]
        XCTAssertEqual(again?["version"] as? Int, Setup.currentVersion, "Later versions have to know what they are reading")
    }

    /// The file as version 2 writes it, the first one with a service and facts.
    func testVersionTwoFileOpens() throws {
        let file = #"{"version":2,"hasPlus":true,"carName":"","photos":[],"glow":"pink","widgetGlow":{"service":"mint"},"clockStyle":"ring","dates":[],"service":{"title":"Oil change","mileage":62500,"inKilometers":false,"day":{"year":2027,"month":3,"day":5}},"facts":{"front":"35 psi","rear":"33 psi","fuel":"Diesel","height":""}}"#
        let setup = try JSONDecoder().decode(Setup.self, from: Data(file.utf8))
        XCTAssertEqual(setup.service, ServiceNote(title: "Oil change", mileage: 62_500, day: Day(year: 2027, month: 3, day: 5)))
        XCTAssertEqual(setup.facts, CarFacts(front: "35 psi", rear: "33 psi", fuel: "Diesel"))
        XCTAssertEqual(setup.glow(for: .service), .mint)
        XCTAssertEqual(try JSONDecoder().decode(Setup.self, from: JSONEncoder().encode(setup)), setup)
    }

    /// The file as version 3 writes it, the first one with words on the photo.
    func testVersionThreeFileOpens() throws {
        let old = try JSONDecoder().decode(Setup.self, from: Data(#"{"version":2,"photos":["a"]}"#.utf8))
        XCTAssertEqual(old.photoWords, PhotoWords(time: true, date: true, name: true), "Older files had none, so everything starts on")
        let file = #"{"version":3,"hasPlus":false,"carName":"Ruby","photos":["a"],"photoWords":{"time":false,"date":true,"name":false},"glow":"pink"}"#
        let setup = try JSONDecoder().decode(Setup.self, from: Data(file.utf8))
        XCTAssertEqual(setup.photoWords, PhotoWords(time: false, date: true, name: false))
        XCTAssertEqual(try JSONDecoder().decode(Setup.self, from: JSONEncoder().encode(setup)), setup)
    }

    func testOneDamagedPartDoesNotCostTheRest() throws {
        let file = #"{"hasPlus":true,"carName":"Midnight","photos":["a"],"glow":"no such color","clockStyle":7}"#
        let setup = try JSONDecoder().decode(Setup.self, from: Data(file.utf8))
        XCTAssertEqual(setup.carName, "Midnight")
        XCTAssertEqual(setup.photos, ["a"])
        XCTAssertEqual(setup.glow, .pink)
        XCTAssertEqual(setup.clockStyle, .ring)
        let live = try JSONDecoder().decode(Live.self, from: Data(#"{"spot":"C12","meterEnds":"soon"}"#.utf8))
        XCTAssertEqual(live, Live(spot: "C12"))
    }
}
