import Foundation

/// Files shared by the app and its widgets. Everything stays on the phone.
enum Store {
    static let group = "group.com.dashpane.app"

    static let folder: URL = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group)
        ?? FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]

    private static let setupURL = folder.appendingPathComponent("setup.json")

    static func photoURL(_ name: String) -> URL { folder.appendingPathComponent("photo-\(name).jpg") }

    static func largePhotoURL(_ name: String) -> URL { folder.appendingPathComponent("large-\(name).jpg") }

    static func load() -> Setup {
        guard let data = try? Data(contentsOf: setupURL),
              let setup = try? JSONDecoder().decode(Setup.self, from: data) else { return Setup() }
        return setup
    }

    static func save(_ setup: Setup) {
        guard let data = try? JSONEncoder().encode(setup) else { return }
        // Widgets also update while the phone is locked in a pocket, so the file must stay readable then.
        try? data.write(to: setupURL, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
    }

    static func savePhoto(_ data: Data, large: Data) throws -> String {
        let name = UUID().uuidString
        try data.write(to: photoURL(name), options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        try large.write(to: largePhotoURL(name), options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        return name
    }

    static func deletePhoto(_ name: String) {
        for url in [photoURL(name), largePhotoURL(name)] { try? FileManager.default.removeItem(at: url) }
    }
}
