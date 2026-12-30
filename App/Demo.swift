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
            Store.save(Live())
            Store.save(nil as Forecast?)
        }
        if arguments.contains("-demo") {
            UserDefaults.standard.set(true, forKey: "started")
            // Plus opens by itself only in the tests that ask for it.
            UserDefaults.standard.set(!arguments.contains("-once"), forKey: "sawPlus")
            var setup = Setup()
            setup.hasPlus = arguments.contains("-plus")
            let small = picture(side: 720), large = picture(side: 1200)
            let count = arguments.contains("-many") ? Setup.maxPhotos : 1
            let parts = PhotoParts(photo: large, cutout: car.cutout?.pngData(), look: try? JSONEncoder().encode(PhotoLook()))
            setup.photos = (0..<count).compactMap { _ in try? Store.savePhoto(small, large: large, parts: parts) }
            setup.carName = localized("Midnight")
            func day(_ days: Int) -> Day { Day(Calendar.here.date(byAdding: .day, value: days, to: .now) ?? .now) }
            setup.dates = [CarDate(title: localized("Registration"), day: day(12), repeats: .year)]
            if arguments.contains("-many") {
                setup.dates += [CarDate(title: localized("Oil change"), day: day(-3), repeats: .halfYear), CarDate(title: localized("Road trip"), day: day(40))]
            }
            (setup.service, setup.facts) = (.example, .example)
            if arguments.contains("-empty") { (setup.carName, setup.service, setup.facts) = ("", nil, CarFacts()) }
            Store.save(weather)
            var live = Live()
            if arguments.contains("-drive") { live.startDrive(at: .now.addingTimeInterval(-65 * 60 - 20)) }
            if arguments.contains("-break") { live.startDrive(at: .now.addingTimeInterval(-125 * 60 - 20)) }
            if arguments.contains("-park") { live.park(at: localized("Level 3, C12"), from: .now.addingTimeInterval(-78 * 60 + 20), until: Date.now.addingTimeInterval(42 * 60 + 20)) }
            Store.save(live)
            // For the store pictures: "MOT|12;Service|48"
            if let list = value(after: "-dates") {
                setup.dates = list.split(separator: ";").compactMap { item in
                    let parts = item.split(separator: "|")
                    return parts.count == 2 ? CarDate(title: localized(String(parts[0])), day: day(Int(parts[1]) ?? 0), repeats: .year) : nil
                }
            }
            if value(after: "-car") != nil { (setup.glow, setup.carName) = (.sky, localized("Ruby")) }
            Store.save(setup)
        }
    }

    /// `-weather snow` puts snow on the widget. Without it nobody has asked for the weather yet.
    private static var weather: Forecast? {
        guard let sky = value(after: "-weather").flatMap(Forecast.Sky.init) else { return nil }
        var weather = Forecast.example(at: WidgetFace.now)
        for hour in weather.hours.indices { weather.hours[hour].celsius = sky == .snow ? -2 : 11 }
        for hour in 0..<2 { weather.hours[hour].sky = sky }
        return weather
    }

    private static func value(after name: String) -> String? {
        let arguments = ProcessInfo.processInfo.arguments
        guard let place = arguments.firstIndex(of: name), place + 1 < arguments.count else { return nil }
        return arguments[place + 1]
    }

    /// The car of the store pictures when a test hands over its folder, else the sample car.
    private static let car: DraftPhoto = {
        guard let folder = value(after: "-car"), let photo = UIImage(contentsOfFile: folder + "/photo.jpg"),
              let cutout = UIImage(contentsOfFile: folder + "/cutout.webp") else { return Hero.sample }
        return DraftPhoto(photo: photo, cutout: cutout, suggestedGlow: .sky)
    }()

    /// With `-nostore`, the App Store cannot be reached.
    static func purchases(_ model: AppModel) -> Purchases {
        guard ProcessInfo.processInfo.arguments.contains("-nostore") else { return Purchases(model: model) }
        return Purchases(model: model, find: { [] }, sync: { throw URLError(.notConnectedToInternet) })
    }

    /// A photo with its car already cut out, because the simulator cannot do that part.
    static var draft: DraftPhoto? {
        guard ProcessInfo.processInfo.arguments.contains("-fit") else { return nil }
        if value(after: "-car") != nil { return car }
        guard let photo = UIImage(data: picture(side: 1200)) else { return nil }
        return DraftPhoto(photo: photo, cutout: car.cutout, suggestedGlow: .orange)
    }

    /// The sample car in the night scene, with a thin green frame that shows if any edge gets cut off.
    private static func picture(side: CGFloat) -> Data {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: CGSize(width: side, height: side), format: format).jpegData(withCompressionQuality: 0.9) {
            PhotoScene.draw(car, look: PhotoLook(glow: value(after: "-car") == nil ? .pink : .sky), in: $0.cgContext, side: side)
            guard ProcessInfo.processInfo.arguments.contains("-frame") else { return }
            UIColor.green.setStroke()
            $0.cgContext.stroke(CGRect(x: 0, y: 0, width: side, height: side).insetBy(dx: side * 0.01, dy: side * 0.01), width: side * 0.02)
        }
    }
}
#endif
