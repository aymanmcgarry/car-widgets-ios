import Foundation

/// Files shared by the app and its widgets. Everything stays on the phone.
enum Store {
    static let group = "group.com.carglance.app"

    static let folder: URL = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group)
        ?? FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]

    static let setupURL = folder.appendingPathComponent("setup.json")

    static func photoURL(_ name: String) -> URL { folder.appendingPathComponent("photo-\(name).jpg") }

    static func largePhotoURL(_ name: String) -> URL { folder.appendingPathComponent("large-\(name).jpg") }

    static func load() -> Setup {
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
    static func save(_ setup: Setup) -> Bool {
        do {
            // Widgets also update while the phone is locked in a pocket, so the file must stay readable then.
            try JSONEncoder().encode(setup).write(to: setupURL, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
            return true
        } catch { return false }
    }

    /// Saves the finished pictures, and the parts they were made from, so the scene can be changed later.
    static func savePhoto(_ data: Data, large: Data, parts: PhotoParts? = nil) throws -> String {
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
        for url in [photoURL(name), largePhotoURL(name), file("source", name, "jpg"), file("cutout", name, "png"), file("look", name, "json")] {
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
