import SwiftUI
import WidgetKit

/// The one place the app reads and changes what the person has set up.
@MainActor @Observable
final class AppModel {
    private(set) var setup = Store.load()
    var path: [Screen] = []
    var showsPlus = false
    var picksPhoto = false
    /// Set right after a purchase, so the main screen can say so.
    var justGotPlus = false
    /// The widget the person was looking at when they opened Plus.
    var wanted: WidgetKindID?
    private(set) var hero: UIImage?

    private let photoMaker = PhotoMaker()

    var started: Bool {
        get { access(keyPath: \.started); return UserDefaults.standard.bool(forKey: "started") }
        set { withMutation(keyPath: \.started) { UserDefaults.standard.set(newValue, forKey: "started") } }
    }

    init() { loadHero() }

    func update(_ change: (inout Setup) -> Void) {
        var next = setup
        change(&next)
        guard next != setup else { return }
        let photosChanged = next.shownPhotos != setup.shownPhotos
        setup = next
        Store.save(next)
        if photosChanged { loadHero() }
        WidgetCenter.shared.reloadAllTimelines()
    }

    func openPlus(for kind: WidgetKindID? = nil) {
        wanted = kind
        showsPlus = true
    }

    func plusBought() {
        justGotPlus = true
        showsPlus = false
        path = []
    }

    private func loadHero() {
        hero = setup.shownPhotos.first.flatMap { UIImage(contentsOfFile: Store.largePhotoURL($0).path) }
    }

    /// Gets a picked photo ready: fixes its size and tries to cut the car out.
    func prepare(_ data: Data) async -> DraftPhoto? { await photoMaker.prepare(data) }

    /// Adds a photo. Without Plus it takes the place of the current one. False means it could not be saved.
    func addPhoto(_ draft: DraftPhoto, look: PhotoLook) async -> Bool {
        guard let small = await photoMaker.render(draft, look: look, side: PhotoMaker.widgetSide),
              let large = await photoMaker.render(draft, look: look, side: PhotoMaker.appSide),
              let name = try? Store.savePhoto(small, large: large) else { return false }
        let old = setup.photos
        update { setup in
            if setup.hasPlus {
                setup.photos = Array((setup.photos + [name]).suffix(Setup.maxPhotos))
            } else {
                // Extra photos from an ended plan stay on the phone in case the person comes back.
                setup.photos = [name] + setup.photos.dropFirst()
            }
            setup.glow = look.glow
        }
        for gone in old where !setup.photos.contains(gone) { Store.deletePhoto(gone) }
        return true
    }

    func removePhoto(_ name: String) {
        update { $0.photos.removeAll { $0 == name } }
        Store.deletePhoto(name)
    }

    func removeAllPhotos() {
        let old = setup.photos
        update { $0.photos = [] }
        old.forEach(Store.deletePhoto)
    }
}

enum Screen: Hashable {
    case photos, edit(WidgetKindID), place, carGuide, phoneGuide, notShowing, settings, privacy
}
