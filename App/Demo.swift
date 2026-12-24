#if DEBUG
import SwiftUI

/// Starting points for tests. Not part of the App Store version.
@MainActor
enum Demo {
    static func prepare() {
        let arguments = ProcessInfo.processInfo.arguments
        if arguments.contains("-fresh") {
            UserDefaults.standard.removeObject(forKey: "started")
            Store.save(Setup())
        }
        if arguments.contains("-demo") {
            UserDefaults.standard.set(true, forKey: "started")
            var setup = Setup()
            setup.hasPlus = arguments.contains("-plus")
            let small = picture(side: 720), large = picture(side: 1200)
            setup.photos = (try? Store.savePhoto(small, large: large)).map { [$0] } ?? []
            setup.carName = "Midnight"
            setup.countdownTitle = "Road trip"
            setup.countdownDate = Calendar.current.date(byAdding: .day, value: 12, to: .now)
            Store.save(setup)
        }
    }

    /// A photo with its car already cut out, because the simulator cannot do that part.
    static var draft: DraftPhoto? {
        guard ProcessInfo.processInfo.arguments.contains("-fit"), let photo = UIImage(data: picture(side: 1200)) else { return nil }
        return DraftPhoto(photo: photo, cutout: Hero.sample.cutout, suggestedGlow: .orange)
    }

    /// The sample car in the night scene, with a thin green frame that shows if any edge gets cut off.
    private static func picture(side: CGFloat) -> Data {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: CGSize(width: side, height: side), format: format).jpegData(withCompressionQuality: 0.9) {
            PhotoScene.draw(Hero.sample, look: PhotoLook(), in: $0.cgContext, side: side)
            guard ProcessInfo.processInfo.arguments.contains("-frame") else { return }
            UIColor.green.setStroke()
            $0.cgContext.stroke(CGRect(x: 0, y: 0, width: side, height: side).insetBy(dx: side * 0.01, dy: side * 0.01), width: side * 0.02)
        }
    }
}
#endif
