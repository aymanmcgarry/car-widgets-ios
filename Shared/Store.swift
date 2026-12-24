import Foundation

/// Files shared by the app and its widgets. Everything stays on the phone.
enum Store {
    static let group = "group.com.dashpane.app"

    static var folder: URL {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group)
            ?? FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }

    static func photoURL(_ name: String) -> URL {
        folder.appendingPathComponent("photo-\(name).jpg")
    }
}
