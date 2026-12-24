import SwiftUI
import WidgetKit
import XCTest
@testable import Carglance

/// Draws every widget the way the Home Screen and the car do.
@MainActor
final class FaceTests: XCTestCase {
    private let morning = Calendar.here.date(from: DateComponents(year: 2026, month: 12, day: 30, hour: 9, minute: 41))!

    private var faces: [(name: String, view: AnyView)] {
        ClockStyle.allCases.map { ("clock-\($0.rawValue)", AnyView(ClockFace(date: morning, style: $0, glow: .pink))) } + [
            ("countdown", AnyView(CountdownFace(title: "Road trip", text: CountdownText(to: morning.addingTimeInterval(12 * 86400), now: morning), glow: .sky))),
            ("name", AnyView(NameFace(name: "Midnight", glow: .violet))),
            ("prompt", AnyView(PromptFace(kind: .name))),
        ]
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
            for (kind, view) in [("name", AnyView(NameFace(name: word, glow: .pink))),
                                 ("countdown", AnyView(CountdownFace(title: word, text: CountdownText(to: morning.addingTimeInterval(9999 * 86400), now: morning), glow: .pink)))] {
                let side = 170
                let pixels = try draw(view, "words-\(kind)-\(index)", mode: .accented, side: side)
                let edge = pixels.indices.filter { $0 % side < 4 || $0 % side >= side - 4 || $0 < side * 4 || $0 >= side * (side - 4) }
                XCTAssertTrue(edge.allSatisfy { pixels[$0][3] == 0 }, "\(kind) \(word)")
            }
        }
    }
}
