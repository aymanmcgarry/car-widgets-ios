#if DEBUG
import StoreKit
import SwiftUI

/// Starting points for tests. Not part of the App Store version.
@MainActor
enum Demo {
    static func prepare() {
        let arguments = ProcessInfo.processInfo.arguments
        // Apple's rating question would cover the screens under test.
        UserDefaults.standard.set(true, forKey: "askedForRating")
        if arguments.contains("-fresh") {
            UserDefaults.standard.removeObject(forKey: "started")
            UserDefaults.standard.removeObject(forKey: "sawPlus")
            Store.save(Setup())
        }
        if arguments.contains("-demo") {
            UserDefaults.standard.set(true, forKey: "started")
            // Plus opens by itself only in the tests that ask for it.
            UserDefaults.standard.set(!arguments.contains("-once"), forKey: "sawPlus")
            var setup = Setup()
            setup.hasPlus = arguments.contains("-plus")
            let small = picture(side: 720), large = picture(side: 1200)
            let count = arguments.contains("-many") ? Setup.maxPhotos : 1
            let parts = PhotoParts(photo: large, cutout: Hero.sample.cutout?.pngData(), look: try? JSONEncoder().encode(PhotoLook()))
            setup.photos = (0..<count).compactMap { _ in try? Store.savePhoto(small, large: large, parts: parts) }
            setup.carName = "Midnight"
            func day(_ days: Int) -> Day { Day(Calendar.here.date(byAdding: .day, value: days, to: .now) ?? .now) }
            setup.dates = [CarDate(title: "Registration", day: day(12), repeats: .year)]
            if arguments.contains("-many") {
                setup.dates += [CarDate(title: "Oil change", day: day(-3), repeats: .halfYear), CarDate(title: "Road trip", day: day(40))]
            }
            Store.save(setup)
        }
    }

    /// With `-nostore`, the App Store cannot be reached.
    static func purchases(_ model: AppModel) -> Purchases {
        guard ProcessInfo.processInfo.arguments.contains("-nostore") else { return Purchases(model: model) }
        return Purchases(model: model, find: { nil }, sync: { throw URLError(.notConnectedToInternet) })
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
