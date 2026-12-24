import ImageIO
import XCTest
@testable import Dashpane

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

    func testGlowStandsOutFromThePaint() {
        XCTAssertEqual(Glow.suited(red: 200, green: 200, blue: 202), .pink)
        XCTAssertNotEqual(Glow.suited(red: 210, green: 40, blue: 120), .pink)
        XCTAssertEqual(Glow.suited(red: 20, green: 40, blue: 140), .orange)
    }
}
