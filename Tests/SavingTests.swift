import XCTest
@testable import Dashpane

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
        where file.pathExtension == "jpg" { try? FileManager.default.removeItem(at: file) }
        Store.save(Setup())
    }
    private func add(_ model: AppModel) async {
        let saved = await model.addPhoto(draft, look: PhotoLook(night: false, glow: .sky))
        XCTAssertTrue(saved)
    }

    func testEverythingComesBack() {
        var setup = Setup(hasPlus: true, carName: "Midnight", photos: ["a"], glow: .mint, widgetGlow: ["name": .sky], clockStyle: .bar)
        setup.countdownTitle = "Road trip"
        setup.countdownDate = .now
        Store.save(setup)
        XCTAssertEqual(Store.load(), setup)
    }

    /// The file as version 1.0 writes it. Later versions must keep reading it.
    func testVersionOneFileOpens() throws {
        let file = #"{"hasPlus":true,"carName":"Midnight","photos":["a","b"],"glow":"mint","widgetGlow":{"name":"sky"},"clockStyle":"bar","countdownTitle":"Road trip","countdownDay":{"year":2027,"month":1,"day":5}}"#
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

    func testDeletingPhotosRemovesTheFiles() async throws {
        let model = AppModel()
        await add(model)
        model.removeAllPhotos()
        let left = try FileManager.default.contentsOfDirectory(atPath: Store.folder.path).filter { $0.hasSuffix(".jpg") }
        XCTAssertEqual(left, [])
        XCTAssertTrue(Store.load().photos.isEmpty)
    }

    func testTheAppAsksForNoPermission() throws {
        let info = try XCTUnwrap(Bundle.main.infoDictionary)
        XCTAssertEqual(info.keys.filter { $0.hasSuffix("UsageDescription") }, [])
        XCTAssertEqual(Bundle.main.bundleIdentifier, "com.dashpane.app")
    }
}
