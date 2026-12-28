import SwiftUI
import WidgetKit
import XCTest
@testable import Carglance

/// Draws every widget the way the Home Screen and the car do.
@MainActor
final class FaceTests: XCTestCase {
    private let morning = Calendar.here.date(from: DateComponents(year: 2026, month: 12, day: 30, hour: 9, minute: 41))!

    private func parked(_ spot: String, _ minutes: Double) -> Live {
        Live(spot: spot, meterStart: morning.addingTimeInterval(-78 * 60), meterEnds: morning.addingTimeInterval(minutes * 60))
    }

    private var faces: [(name: String, view: AnyView)] {
        let others: [(name: String, view: AnyView)] = [
            ("countdown", AnyView(CountdownFace(title: "Road trip", text: CountdownText(to: morning.addingTimeInterval(12 * 86400), now: morning), glow: .sky))),
            ("name", AnyView(NameFace(name: "Midnight", glow: .violet))),
            ("drive-ready", AnyView(DriveFace(live: Live(), date: morning, glow: .mint))),
            ("drive", AnyView(DriveFace(live: Live(driveStart: morning.addingTimeInterval(-65 * 60)), date: morning, glow: .mint))),
            ("drive-break", AnyView(DriveFace(live: Live(driveStart: morning.addingTimeInterval(-155 * 60)), date: morning, glow: .mint))),
            ("parking-empty", AnyView(ParkingFace(live: Live(), date: morning, glow: .orange))),
            ("parking", AnyView(ParkingFace(live: parked("Level 3, C12", 42), date: morning, glow: .orange))),
            ("parking-meter", AnyView(ParkingFace(live: parked("", 95), date: morning, glow: .orange))),
            ("parking-over", AnyView(ParkingFace(live: parked("Level 3, C12", -4), date: morning, glow: .orange))),
            ("parking-spot", AnyView(ParkingFace(live: Live(spot: "Level 3, C12"), date: morning, glow: .orange))),
            ("service", AnyView(ServiceFace(note: ServiceNote(mileage: 62_500), glow: .orange))),
            ("service-both", AnyView(ServiceFace(note: ServiceNote(title: "Tire rotation", mileage: 62_500, day: Day(year: 2027, month: 3, day: 5)), glow: .pink))),
            ("service-day", AnyView(ServiceFace(note: ServiceNote(title: "Inspection", day: Day(year: 2027, month: 3, day: 5)), glow: .sky))),
            ("facts", AnyView(FactsFace(facts: .example, glow: .sky))),
            ("facts-two", AnyView(FactsFace(facts: CarFacts(front: "2.4 bar", rear: "2.6 bar"), glow: .sky))),
            ("prompt", AnyView(PromptFace(kind: .name))),
        ]
        return ClockStyle.allCases.map { ("clock-\($0.rawValue)", AnyView(ClockFace(date: morning, style: $0, glow: .pink))) } + others
    }

    /// The picture as red, green, blue and see-through values.
    private func draw(_ view: some View, _ name: String, mode: WidgetRenderingMode = .fullColor, side: Int = 170) throws -> [[UInt8]] {
        let renderer = ImageRenderer(content: view.frame(width: CGFloat(side), height: CGFloat(side)).environment(\.widgetRenderingMode, mode))
        let image = try XCTUnwrap(renderer.uiImage, name)
        let shot = XCTAttachment(image: image)
        shot.name = "face-\(name)"
        shot.lifetime = .keepAlways
        add(shot)
        var bytes = [UInt8](repeating: 0, count: side * side * 4)
        let context = CGContext(data: &bytes, width: side, height: side, bitsPerComponent: 8, bytesPerRow: side * 4,
                                space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        context?.draw(try XCTUnwrap(image.cgImage), in: CGRect(x: 0, y: 0, width: side, height: side))
        context?.flush()
        return stride(from: 0, to: bytes.count, by: 4).map { Array(bytes[$0..<$0 + 4]) }
    }

    /// The car takes away the system's background, so each widget has to bring its own.
    func testEveryWidgetPaintsItsOwnBackground() throws {
        for face in faces {
            let pixels = try draw(face.view, face.name)
            XCTAssertTrue(pixels.allSatisfy { $0[3] == 255 }, face.name)
            XCTAssertTrue(pixels.contains { $0.prefix(3).allSatisfy { $0 > 190 } }, "\(face.name) has no light text")
        }
    }

    /// Clear and Tinted turn everything painted white. A painted background would hide the words.
    func testClearAndTintedLooksStayReadable() throws {
        for face in faces {
            let pixels = try draw(face.view, "tinted-\(face.name)", mode: .accented)
            XCTAssertEqual(pixels[0][3], 0, face.name)
            let painted = pixels.filter { $0[3] > 200 }.count
            XCTAssertTrue((40..<pixels.count / 2).contains(painted), "\(face.name): \(painted)")
        }
    }

    /// Every scene is drawn, and no two look alike.
    func testEveryScene() throws {
        var seen: [[[UInt8]]] = []
        for scene in Backdrop.allCases {
            let pixels = try draw(SceneTile(scene: scene, car: nil, glow: .pink), "scene-\(scene.rawValue)", side: 340)
            XCTAssertTrue(pixels.allSatisfy { $0[3] == 255 }, scene.rawValue)
            XCTAssertGreaterThan(Set(pixels).count, 2000, scene.rawValue)
            XCTAssertFalse(seen.contains(pixels), scene.rawValue)
            seen.append(pixels)
        }
    }

    /// The sky that follows the clock looks different at every time of day.
    func testEverySky() throws {
        var seen: [Data] = []
        for part in DayPart.allCases {
            let size = CGSize(width: 340, height: 340)
            let picture = UIGraphicsImageRenderer(size: size).image { PhotoScene.draw(Hero.sample, look: PhotoLook(scene: .sky), in: $0.cgContext, side: 340, part: part) }
            let shot = XCTAttachment(image: picture)
            shot.name = "sky-\(part.rawValue)"
            shot.lifetime = .keepAlways
            add(shot)
            let data = try XCTUnwrap(picture.pngData())
            XCTAssertFalse(seen.contains(data), part.rawValue)
            seen.append(data)
        }
    }

    /// Nothing may touch the edge, whatever people type.
    func testOddWordsStayInside() throws {
        let words = ["", "W", "WWWWWWWWWWWWWWWWWW", "🚗🏁🚗🏁🚗🏁", "سيارتي السريعة جدا", "愛車の名前はとても長い", "Two  words", "'\"<&>\\"]
        for (index, word) in words.enumerated() {
            let views: [(String, AnyView)] = [("name", AnyView(NameFace(name: word, glow: .pink))),
                                 ("countdown", AnyView(CountdownFace(title: word, text: CountdownText(to: morning.addingTimeInterval(9999 * 86400), now: morning), glow: .pink))),
                                 ("parking", AnyView(ParkingFace(live: parked(word, 1439), date: morning, glow: .pink))),
                                 ("spot", AnyView(ParkingFace(live: Live(spot: word), date: morning, glow: .pink))),
                                 ("service", AnyView(ServiceFace(note: ServiceNote(title: word, mileage: 9_999_999, inKilometers: true, day: Day(year: 2027, month: 12, day: 28)), glow: .pink))),
                                 ("facts", AnyView(FactsFace(facts: CarFacts(front: word, rear: word, fuel: word, height: word), glow: .pink)))]
            // Without any facts the widget shows its example, so there is nothing of its own to draw.
            for (kind, view) in views where !(kind == "facts" && word.isEmpty) {
                let side = 170
                let pixels = try draw(view, "words-\(kind)-\(index)", mode: .accented, side: side)
                let edge = pixels.indices.filter { $0 % side < 4 || $0 % side >= side - 4 || $0 < side * 4 || $0 >= side * (side - 4) }
                XCTAssertTrue(edge.allSatisfy { pixels[$0][3] == 0 }, "\(kind) \(word)")
            }
        }
    }
}
