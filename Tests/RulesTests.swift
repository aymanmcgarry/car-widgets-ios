import ImageIO
import XCTest
@testable import Dashpane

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

    func testGlowStandsOutFromThePaint() {
        XCTAssertEqual(Glow.suited(red: 200, green: 200, blue: 202), .pink)
        XCTAssertNotEqual(Glow.suited(red: 210, green: 40, blue: 120), .pink)
        XCTAssertEqual(Glow.suited(red: 20, green: 40, blue: 140), .orange)
    }
}

final class PhotoTests: XCTestCase {
    private func jpeg(_ size: CGSize) -> Data {
        UIGraphicsImageRenderer(size: size).jpegData(withCompressionQuality: 0.8) {
            UIColor.gray.setFill(); $0.fill(CGRect(origin: .zero, size: size))
        }
    }

    func testPhotoBecomesASmallSquare() async throws {
        let maker = PhotoMaker()
        let prepared = await maker.prepare(jpeg(CGSize(width: 1500, height: 900)))
        let draft = try XCTUnwrap(prepared)
        XCTAssertLessThanOrEqual(max(draft.photo.size.width, draft.photo.size.height), 1400)
        let data = await maker.render(draft, look: PhotoLook(night: false), side: PhotoMaker.widgetSide)
        let image = try XCTUnwrap(data.flatMap(UIImage.init(data:)))
        XCTAssertEqual(image.size, CGSize(width: 720, height: 720))
    }

    func testOddPhotosStillFit() async throws {
        let maker = PhotoMaker()
        // Wide, tall, tiny and 48 megapixels.
        for size in [CGSize(width: 6000, height: 300), CGSize(width: 300, height: 6000), CGSize(width: 12, height: 9), CGSize(width: 8000, height: 6000)] {
            let format = UIGraphicsImageRendererFormat()
            format.scale = 1
            let file = UIGraphicsImageRenderer(size: size, format: format).jpegData(withCompressionQuality: 0.5) {
                UIColor.gray.setFill(); $0.fill(CGRect(origin: .zero, size: size))
            }
            let prepared = await maker.prepare(file)
            let draft = try XCTUnwrap(prepared, "\(size)")
            let data = await maker.render(draft, look: PhotoLook(night: false), side: PhotoMaker.widgetSide)
            XCTAssertEqual(data.flatMap(UIImage.init(data:))?.size.width, 720, "\(size)")
        }
    }

    func testAPhotoTakenSidewaysIsTurned() async throws {
        let plain = try XCTUnwrap(UIImage(data: jpeg(CGSize(width: 400, height: 200)))?.cgImage)
        let file = NSMutableData()
        let writer = try XCTUnwrap(CGImageDestinationCreateWithData(file, "public.jpeg" as CFString, 1, nil))
        CGImageDestinationAddImage(writer, plain, [kCGImagePropertyOrientation: 6] as CFDictionary)
        XCTAssertTrue(CGImageDestinationFinalize(writer))
        let draft = await PhotoMaker().prepare(file as Data)
        let size = try XCTUnwrap(draft?.photo.size)
        XCTAssertGreaterThan(size.height, size.width)
    }

    func testAFileThatIsNotAPhotoIsRefused() async {
        let draft = await PhotoMaker().prepare(Data("not a photo".utf8))
        XCTAssertNil(draft)
    }

    func testAPlainPhotoNeverShowsEmptyEdges() {
        let draft = DraftPhoto(photo: UIImage(data: jpeg(CGSize(width: 800, height: 400)))!, cutout: nil, suggestedGlow: .pink)
        let look = PhotoLook(night: false, zoom: 0.3, offset: CGSize(width: 9, height: 9)).kept(inside: draft)
        XCTAssertEqual(look.zoom, 1)
        XCTAssertEqual(look.offset.width, 0.5, accuracy: 0.001)
        XCTAssertEqual(look.offset.height, 0, accuracy: 0.001)
    }
}
