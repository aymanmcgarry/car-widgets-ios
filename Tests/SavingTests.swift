import CoreLocation
import XCTest
@testable import Carglance

/// What is saved on the phone, and what happens when it is damaged or full.
@MainActor
final class SavingTests: XCTestCase {
    private let picture = UIGraphicsImageRenderer(size: CGSize(width: 300, height: 300)).jpegData(withCompressionQuality: 0.8) {
        UIColor.gray.setFill(); $0.fill(CGRect(x: 0, y: 0, width: 300, height: 300))
    }
    private var draft: DraftPhoto { DraftPhoto(photo: UIImage(data: picture)!, cutout: nil, suggestedGlow: .pink) }

    override func setUp() async throws { clear() }
    override func tearDown() async throws { clear() }

    private func clear() {
        for file in (try? FileManager.default.contentsOfDirectory(at: Store.folder, includingPropertiesForKeys: nil)) ?? []
        where ["jpg", "png"].contains(file.pathExtension) || file.lastPathComponent.hasPrefix("look-") { try? FileManager.default.removeItem(at: file) }
        Store.save(Setup())
        Store.save(Live())
        Store.save(nil as Forecast?)
    }
    private func add(_ model: AppModel) async {
        let saved = await model.addPhoto(draft, look: PhotoLook(scene: nil, glow: .sky))
        XCTAssertTrue(saved)
    }

    func testEverythingComesBack() {
        var setup = Setup(hasPlus: true, carName: "Midnight", photos: ["a"], photoWords: PhotoWords(time: false), glow: .mint, widgetGlow: ["clock": .sky], clockStyle: .bar)
        setup.dates = [CarDate(title: "Registration", day: Day(.now), repeats: .year)]
        setup.service = ServiceNote(title: "Tires", mileage: 62_500, day: Day(year: 2027, month: 3, day: 5))
        setup.facts = CarFacts(front: "35 psi", fuel: "Diesel")
        setup.live.park(at: "Level 3", from: .now, until: .now.addingTimeInterval(3600))
        Store.save(setup)
        Store.save(setup.live)
        XCTAssertEqual(Store.load(), setup)
    }

    func testPlusOpensByItselfOnlyWhenNobodyIsBusy() {
        let model = AppModel(), old = (model.started, model.sawPlus)
        defer { (model.started, model.sawPlus) = old }
        model.sawPlus = false
        model.started = false
        XCTAssertFalse(model.mayShowPlusOnce, "Not during the first steps")
        model.started = true
        XCTAssertTrue(model.mayShowPlusOnce)
        model.path = [.place]
        XCTAssertFalse(model.mayShowPlusOnce, "Not while they are on another page")
        model.path = []
        model.draft = draft
        XCTAssertFalse(model.mayShowPlusOnce, "Not while they fit a photo")
        model.draft = nil
        model.update { $0.hasPlus = true }
        XCTAssertFalse(model.mayShowPlusOnce, "Not for people who pay")
        model.update { $0.hasPlus = false }
        model.sawPlus = true
        XCTAssertFalse(model.mayShowPlusOnce, "Not twice")
    }

    func testTheRatingQuestionComesOnceAfterTheThirdThingTheyFinish() async {
        let model = AppModel(), old = (model.started, model.sawPlus, model.finishedCount, model.askedForRating)
        defer { (model.started, model.sawPlus, model.finishedCount, model.askedForRating) = old }
        (model.started, model.sawPlus, model.finishedCount, model.askedForRating) = (true, true, 0, false)
        await add(model)
        XCTAssertFalse(model.mayAskForRating, "Not after the first photo")
        let date = CarDate(title: "Oil change", day: Day(.now), repeats: .halfYear)
        model.update { $0.keep(date) }
        model.finish(date.id)
        XCTAssertFalse(model.mayAskForRating)
        model.finish(date.id)
        XCTAssertTrue(model.mayAskForRating)
        XCTAssertEqual(model.justFinished, 3)
        model.sawPlus = false
        XCTAssertFalse(model.mayAskForRating, "Plus may still open by itself")
        model.sawPlus = true
        model.openedPlus = true
        XCTAssertFalse(model.mayAskForRating, "Not next to Plus")
        model.openedPlus = false
        model.draft = draft
        XCTAssertFalse(model.mayAskForRating, "Not while they fit a photo")
        model.draft = nil
        model.askedForRating = true
        XCTAssertFalse(model.mayAskForRating, "Not twice")
    }

    func testASkyThatFollowsTheClockKeepsAPictureForEachTime() async throws {
        let model = AppModel()
        let car = DraftPhoto(photo: UIImage(data: picture)!, cutout: Hero.sample.cutout, suggestedGlow: .pink)
        let isSaved = await model.addPhoto(car, look: PhotoLook(scene: .sky))
        XCTAssertTrue(isSaved)
        let name = try XCTUnwrap(model.setup.photos.first)
        let midnight = Calendar.here.startOfDay(for: .now)
        let shown = [6, 12, 18, 20, 23].compactMap { hour in
            Calendar.here.date(bySettingHour: hour, minute: 0, second: 0, of: midnight).flatMap { try? Data(contentsOf: Store.picture(of: name, at: $0)) }
        }
        XCTAssertEqual(Set(shown).count, 5)
        model.removePhoto(name)
        let left = try FileManager.default.contentsOfDirectory(atPath: Store.folder.path).filter { $0.contains(name) }
        XCTAssertEqual(left, [], "Every picture is gone")
    }

    func testDatesAndNameCanBeSavedWithoutPlus() {
        var setup = Setup(hasPlus: true)
        XCTAssertEqual(setup.writtenOut, "")
        setup.carName = "Ruby"
        setup.keep(CarDate(title: "Road trip", day: Day(year: 2027, month: 8, day: 3)))
        setup.keep(CarDate(title: "Registration", day: Day(year: 2027, month: 1, day: 5), repeats: .year))
        setup.service = ServiceNote(mileage: 62_500)
        setup.facts = CarFacts(front: "35 psi", height: "6 ft")
        setup.live.spot = "Level 3"
        setup.hasPlus = false
        let lines = setup.writtenOut.split(separator: "\n")
        let written = Day(year: 2027, month: 1, day: 5).date().formatted(date: .long, time: .omitted)  // other calendars have other years
        XCTAssertEqual(lines.count, 7, "Also what only shows with Plus")
        XCTAssertEqual(lines.first, "Ruby")
        XCTAssertTrue(lines[1].hasPrefix("Registration: ") && lines[1].contains(written) && lines[1].contains(CarDate.Repeats.year.title))
        XCTAssertTrue(lines[2].hasPrefix("Road trip: ") && !lines[2].contains("("))
        XCTAssertEqual(lines[3...].map(String.init), ["Oil change: \(62_500.formatted()) mi", "Front: 35 psi", "Height: 6 ft", "Level 3"])
    }

    func testAHalfWrittenFileKeepsThePhotos() throws {
        let name = try Store.savePhoto(picture, large: picture)
        try Data(#"{"hasPlus":true,"carNa"#.utf8).write(to: Store.setupURL)
        XCTAssertEqual(Store.load().photos, [name])
    }

    func testFreeReplacesThePhotoAndPlusKeepsTwenty() async {
        let model = AppModel()
        await add(model)
        let first = model.setup.photos
        await add(model)
        XCTAssertEqual(model.setup.photos.count, 1)
        XCTAssertNotEqual(model.setup.photos, first)
        XCTAssertFalse(FileManager.default.fileExists(atPath: Store.photoURL(first[0]).path))
        XCTAssertEqual(model.setup.glow, .sky)

        model.update { $0.hasPlus = true }
        for _ in 1..<Setup.maxPhotos { await add(model) }
        XCTAssertEqual(model.setup.shownPhotos.count, 20)
        XCTAssertEqual(Set(model.setup.photos).count, 20)
        XCTAssertTrue(model.setup.photos.allSatisfy { FileManager.default.fileExists(atPath: Store.photoURL($0).path) })

        let start = Date.now
        XCTAssertEqual(AppModel().setup.photos.count, 20)
        XCTAssertLessThan(Date.now.timeIntervalSince(start), 2)
    }

    func testTheSceneCanBeChangedLater() async throws {
        let model = AppModel()
        model.update { $0.hasPlus = true }
        let cutout = UIGraphicsImageRenderer(size: CGSize(width: 200, height: 80)).image { UIColor.red.setFill(); $0.fill(CGRect(x: 20, y: 20, width: 160, height: 50)) }
        let first = DraftPhoto(photo: UIImage(data: picture)!, cutout: cutout, suggestedGlow: .pink)
        await add(model)
        let saved = await model.addPhoto(first, look: PhotoLook(scene: .night, glow: .mint, zoom: 1.4))
        XCTAssertTrue(saved)
        let names = model.setup.photos

        await model.change(names[0], scene: .rain)
        let opened = try XCTUnwrap(model.draft)
        XCTAssertEqual(opened.look, PhotoLook(scene: .rain, glow: .mint, zoom: 1.4))
        XCTAssertNotNil(opened.cutout)
        let changed = await model.addPhoto(opened, look: opened.look!)
        XCTAssertTrue(changed)
        XCTAssertEqual(model.setup.photos.count, 2, "It takes the place of the old one")
        XCTAssertEqual(model.setup.photos[1], names[1])
        XCTAssertFalse(FileManager.default.fileExists(atPath: Store.photoURL(names[0]).path))
    }

    func testARefundKeepsEverythingThePersonMade() {
        let model = AppModel()
        model.update { $0 = Setup(hasPlus: true, carName: "Midnight", photos: ["a", "b"], clockStyle: .dial) }
        model.update { $0.hasPlus = false }
        XCTAssertEqual(Store.load().photos, ["a", "b"])
        XCTAssertEqual(Store.load().carName, "Midnight")
        XCTAssertEqual(model.setup.shownPhotos, ["a"])
        model.update { $0.hasPlus = true }
        XCTAssertEqual(model.setup.shownPhotos, ["a", "b"])
        XCTAssertEqual(model.setup.shownClockStyle, .dial)
    }

    /// The setup file cannot be written, like on a phone without any space left.
    func testAFullPhoneSaysSoAndKeepsWhatWasThere() async throws {
        let model = AppModel()
        await add(model)
        let before = model.setup, files = FileManager.default
        try files.removeItem(at: Store.setupURL)
        try files.createDirectory(at: Store.setupURL.appendingPathComponent("in the way"), withIntermediateDirectories: true)
        defer { try? files.removeItem(at: Store.setupURL) }

        let saved = await model.addPhoto(draft, look: PhotoLook(scene: nil, glow: .mint))
        XCTAssertFalse(saved)
        XCTAssertEqual(model.setup, before)
        XCTAssertTrue(files.fileExists(atPath: Store.photoURL(before.photos[0]).path), "The old photo is still there")
        XCTAssertEqual(try files.contentsOfDirectory(atPath: Store.folder.path).filter { $0.hasPrefix("photo-") }.count, 1)

        XCTAssertFalse(model.couldNotSave)
        model.update { $0.carName = "Midnight" }
        XCTAssertTrue(model.couldNotSave)
    }

    func testLooksFromVersionOneOpen() throws {
        func open(_ file: String) throws -> PhotoLook { try JSONDecoder().decode(PhotoLook.self, from: Data(file.utf8)) }
        XCTAssertEqual(try open(#"{"scene":"rain","glow":"mint","zoom":1.4,"offset":[0.1,-0.2]}"#),
                       PhotoLook(scene: .rain, glow: .mint, zoom: 1.4, offset: CGSize(width: 0.1, height: -0.2)))
        XCTAssertNil(try open(#"{"glow":"mint","zoom":1,"offset":[0,0]}"#).scene, "Their own background")
        XCTAssertEqual(try open(#"{"scene":"no such scene"}"#), PhotoLook())
        let own = PhotoLook(scene: nil, glow: .sky, zoom: 2)
        XCTAssertEqual(try JSONDecoder().decode(PhotoLook.self, from: JSONEncoder().encode(own)), own)
    }

    /// Also the photos that only show with Plus.
    func testEveryPictureCanBeSavedWithoutPlus() async throws {
        let model = AppModel()
        model.update { $0.hasPlus = true }
        await add(model)
        await add(model)
        model.update { $0.hasPlus = false }
        XCTAssertEqual(model.setup.photos.count, 2)
        for name in model.setup.photos { XCTAssertNotNil(UIImage(contentsOfFile: Store.largePhotoURL(name).path)) }
    }

    func testDeletingEverythingRemovesTheFilesAndKeepsPlus() async throws {
        let model = AppModel()
        await add(model)
        model.update { $0.hasPlus = true; $0.carName = "Midnight"; $0.dates = [CarDate(title: "Registration", day: Day(.now))] }
        XCTAssertTrue(model.hasMadeSomething)
        model.deleteEverything()
        XCTAssertFalse(model.hasMadeSomething)
        XCTAssertEqual(Store.load(), Setup(hasPlus: true))
        let left = try FileManager.default.contentsOfDirectory(atPath: Store.folder.path).filter { file in ["photo-", "large-", "source-", "cutout-", "look-"].contains { file.hasPrefix($0) } }
        XCTAssertEqual(left, [])
    }

    /// Apple's answer is kept with a rough place, asked for again only when it is old, and gone when the person deletes everything.
    func testTheWeatherIsKeptAndDeleted() async throws {
        let ask = WeatherCheck.ask
        defer { WeatherCheck.ask = ask }
        let now = Date.now, home = CLLocation(latitude: 41.87654321, longitude: -87.62345678)
        var asked = 0
        var sent: CLLocation?
        WeatherCheck.ask = { place in (asked, sent) = (asked + 1, place); return [Forecast.Hour(start: now, celsius: -2, sky: .snow)] }
        let model = AppModel()
        XCTAssertTrue(model.setup.isUnset(.weather))
        await model.refreshWeather(at: nil)
        XCTAssertEqual(asked, 0, "Nobody knows where yet")
        XCTAssertTrue(model.weatherFailed)
        await model.refreshWeather(at: home)
        XCTAssertFalse(model.weatherFailed)
        XCTAssertEqual(model.setup.weather?.hours.first?.sky, .snow)
        XCTAssertEqual(model.setup.weather?.latitude, 41.88, "About a kilometer, not the front door")
        XCTAssertEqual(sent?.coordinate.latitude, 41.88, "Apple gets no more than that either")
        XCTAssertEqual(sent?.coordinate.longitude, -87.62)
        XCTAssertTrue(model.hasMadeSomething)
        await model.refreshWeather(at: home)
        XCTAssertEqual(asked, 1, "Still fresh")
        WeatherCheck.ask = { _ in throw URLError(.notConnectedToInternet) }
        let later = await WeatherCheck.refresh(at: nil, now: now.addingTimeInterval(4 * 3600))
        XCTAssertFalse(later)
        XCTAssertEqual(Store.load().weather?.hours.first?.sky, .snow, "The last answer stays")
        model.deleteEverything()
        XCTAssertNil(model.setup.weather)
        XCTAssertNil(Store.loadWeather())
        XCTAssertFalse(model.hasMadeSomething)
    }

    /// Putting a finished picture in the photo library, and a rough place for the weather. Both only after a tap.
    /// British, Australian and Canadian spelling in the app itself, not only on its store page.
    func testColourAndTyresInOtherEnglishCountries() throws {
        for (language, tires, color) in [("en-GB", "Rear tyres", "Glow colour"), ("en-CA", "Rear tires", "Glow colour")] {
            let words = try XCTUnwrap(Bundle.main.path(forResource: language, ofType: "lproj").flatMap(Bundle.init(path:)), language)
            XCTAssertEqual(words.localizedString(forKey: "Rear tires", value: nil, table: nil), tires)
            XCTAssertEqual(words.localizedString(forKey: "Glow color", value: nil, table: nil), color)
            XCTAssertEqual(words.localizedString(forKey: "Settings", value: nil, table: nil), "Settings", "Everything else stays as it is")
        }
        XCTAssertEqual(Bundle.preferredLocalizations(from: Bundle.main.localizations, forPreferences: ["en-AU"]).first, "en-GB")
        XCTAssertEqual(Bundle.preferredLocalizations(from: Bundle.main.localizations, forPreferences: ["en-US"]).first, "en")
    }

    func testTheAppAsksForTwoThingsOnly() throws {
        let info = try XCTUnwrap(Bundle.main.infoDictionary)
        XCTAssertEqual(info.keys.filter { $0.hasSuffix("UsageDescription") }.sorted(), ["NSLocationWhenInUseUsageDescription", "NSPhotoLibraryAddUsageDescription"])
        XCTAssertEqual(info["NSLocationDefaultAccuracyReduced"] as? Bool, true)
        XCTAssertEqual(Bundle.main.bundleIdentifier, "com.carglance.app")
    }
}
