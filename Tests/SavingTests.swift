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
    }
    private func add(_ model: AppModel) async {
        let saved = await model.addPhoto(draft, look: PhotoLook(scene: nil, glow: .sky))
        XCTAssertTrue(saved)
    }

    func testEverythingComesBack() {
        var setup = Setup(hasPlus: true, carName: "Midnight", photos: ["a"], glow: .mint, widgetGlow: ["name": .sky], clockStyle: .bar)
        setup.countdownTitle = "Road trip"
        setup.countdownDate = .now
        Store.save(setup)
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

    func testDeletingPhotosRemovesTheFiles() async throws {
        let model = AppModel()
        await add(model)
        model.removeAllPhotos()
        let left = try FileManager.default.contentsOfDirectory(atPath: Store.folder.path).filter { file in ["photo-", "large-", "source-", "cutout-", "look-"].contains { file.hasPrefix($0) } }
        XCTAssertEqual(left, [])
        XCTAssertTrue(Store.load().photos.isEmpty)
    }

    func testTheAppAsksForNoPermission() throws {
        let info = try XCTUnwrap(Bundle.main.infoDictionary)
        XCTAssertEqual(info.keys.filter { $0.hasSuffix("UsageDescription") }, [])
        XCTAssertEqual(Bundle.main.bundleIdentifier, "com.carglance.app")
    }
}
