import Foundation

/// Files shared by the app and its widgets. Everything stays on the phone.
enum Store {
    static let group = "group.com.carglance.app"

    static let folder: URL = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group)
        ?? FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]

    static let setupURL = folder.appendingPathComponent("setup.json")

    static func photoURL(_ name: String) -> URL { folder.appendingPathComponent("photo-\(name).jpg") }

    static func largePhotoURL(_ name: String) -> URL { folder.appendingPathComponent("large-\(name).jpg") }

    /// The picture to show at a moment. Only a photo whose sky follows the clock has more than one.
    static func picture(of name: String, at date: Date = .now, large: Bool = false) -> URL {
        let sky = skyURL(name, DayPart(at: date), large: large)
        if FileManager.default.fileExists(atPath: sky.path) { return sky }
        return large ? largePhotoURL(name) : photoURL(name)
    }
    private static func skyURL(_ name: String, _ part: DayPart, large: Bool) -> URL { file("\(large ? "largesky" : "sky")-\(part.rawValue)", name, "jpg") }

    /// The setup with the drive or parking spot of this moment.
    static func load() -> Setup {
        var setup = loadSetup()
        setup.live = loadLive()
        setup.weather = loadWeather()
        return setup
    }

    private static let liveURL = folder.appendingPathComponent("live.json")

    static func loadLive() -> Live {
        (try? Data(contentsOf: liveURL)).flatMap { try? JSONDecoder().decode(Live.self, from: $0) } ?? Live()
    }
    /// A tap on a widget changes only this file, so it never gets in the way of what the app saves.
    @discardableResult
    static func save(_ live: Live) -> Bool { write(live, to: liveURL) }

    private static let weatherURL = folder.appendingPathComponent("weather.json")

    static func loadWeather() -> Forecast? {
        (try? Data(contentsOf: weatherURL)).flatMap { try? JSONDecoder().decode(Forecast.self, from: $0) }
    }
    /// Nil forgets it, and with it the place it was for.
    static func save(_ weather: Forecast?) {
        if let weather { _ = write(weather, to: weatherURL) } else { try? FileManager.default.removeItem(at: weatherURL) }
    }

    private static func loadSetup() -> Setup {
        guard let data = try? Data(contentsOf: setupURL) else { return Setup() }
        if let setup = try? JSONDecoder().decode(Setup.self, from: data) { return setup }
        // The file is damaged. The photos are separate files, so they can be found again.
        var setup = Setup()
        let files = (try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? []
        setup.photos = files.filter { $0.hasPrefix("photo-") && $0.hasSuffix(".jpg") }.map { String($0.dropFirst(6).dropLast(4)) }
        return setup
    }

    /// False when the phone is full. What was saved before is still there then.
    @discardableResult
    static func save(_ setup: Setup) -> Bool { write(setup, to: setupURL) }

    private static func write(_ value: some Encodable, to url: URL) -> Bool {
        do {
            // Widgets also update while the phone is locked in a pocket, so the file must stay readable then.
            try JSONEncoder().encode(value).write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
            return true
        } catch { return false }
    }

    /// Saves the finished pictures, and the parts they were made from, so the scene can be changed later.
    static func savePhoto(_ data: Data, large: Data, parts: PhotoParts? = nil, skies: [DayPart: (small: Data, large: Data)] = [:]) throws -> String {
        let name = UUID().uuidString
        func write(_ data: Data?, to url: URL) throws {
            try data?.write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        }
        do {
            try write(data, to: photoURL(name))
            try write(large, to: largePhotoURL(name))
            try write(parts?.photo, to: file("source", name, "jpg"))
            try write(parts?.cutout, to: file("cutout", name, "png"))
            try write(parts?.look, to: file("look", name, "json"))
            for (part, sky) in skies {
                try write(sky.small, to: skyURL(name, part, large: false))
                try write(sky.large, to: skyURL(name, part, large: true))
            }
        } catch {
            // Half a photo is no use and takes up space the phone does not have.
            deletePhoto(name)
            throw error
        }
        return name
    }

    static func parts(of name: String) -> PhotoParts? {
        guard let photo = try? Data(contentsOf: file("source", name, "jpg")) else { return nil }
        return PhotoParts(photo: photo, cutout: try? Data(contentsOf: file("cutout", name, "png")), look: try? Data(contentsOf: file("look", name, "json")))
    }

    static func deletePhoto(_ name: String) {
        let skies = DayPart.allCases.flatMap { [skyURL(name, $0, large: false), skyURL(name, $0, large: true)] }
        for url in [photoURL(name), largePhotoURL(name), file("source", name, "jpg"), file("cutout", name, "png"), file("look", name, "json")] + skies {
            try? FileManager.default.removeItem(at: url)
        }
    }

    private static func file(_ kind: String, _ name: String, _ type: String) -> URL { folder.appendingPathComponent("\(kind)-\(name).\(type)") }
}

/// What a widget picture was made from.
struct PhotoParts {
    var photo: Data
    var cutout: Data?
    var look: Data?
}
