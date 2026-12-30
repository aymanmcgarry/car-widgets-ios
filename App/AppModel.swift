import CoreLocation
import SwiftUI
import WidgetKit

/// The one place the app reads and changes what the person has set up.
@MainActor @Observable
final class AppModel {
    private(set) var setup = Store.load()
    var path: [Screen] = [] { didSet { trace("path \(path)") } }
    var showsPlus = false { didSet { trace("showsPlus \(showsPlus)") } }
    /// True where no clock stands above the app, as on the outer screen of an iPhone Duo. Kept up to date by `RootView`.
    var buttonsAreAtTheTop = false
    var picksPhoto = false
    /// Set right after a purchase, so the main screen can say so.
    var justGotPlus = false
    /// The widget the person was looking at when they opened Plus.
    var wanted: WidgetKindID?
    private(set) var hero: UIImage?
    /// The photo being fitted. Setting it opens the fitting screen.
    var draft: DraftPhoto?

    /// The phone was full, so the last change is only kept until the app closes.
    var couldNotSave = false

    private let photoMaker = PhotoMaker()

    private(set) var checksWeather = false
    private(set) var weatherFailed = false
    /// The person said no to Apple's question about their location, or turned it off later.
    private(set) var placeIsOff = false
    private let locator = Locator()

    /// Brings the weather up to date. Only a tap may lead to Apple's question about the location.
    func checkWeather(asks: Bool = false) async {
        guard !checksWeather, Self.asksForPlace else { return }
        checksWeather = true
        defer { checksWeather = false }
        if asks { await locator.ask() }
        placeIsOff = locator.isDenied
        guard locator.isAllowed else { return }
        await refreshWeather(at: await locator.place())
    }

    /// The simulator has no weather, so the tests bring their own.
    private static var asksForPlace: Bool {
        #if DEBUG
        !ProcessInfo.processInfo.arguments.contains("-weather")
        #else
        true
        #endif
    }

    func refreshWeather(at place: CLLocation?) async {
        weatherFailed = await !WeatherCheck.refresh(at: place)
        readWeather()
        WidgetCenter.shared.reloadTimelines(ofKind: WidgetKindID.weather.rawValue)
    }

    /// The widget asks for it too.
    func readWeather() {
        let weather = Store.loadWeather()
        if weather != setup.weather { setup.weather = weather }
    }

    var started: Bool {
        get { access(keyPath: \.started); return UserDefaults.standard.bool(forKey: "started") }
        set { withMutation(keyPath: \.started) { UserDefaults.standard.set(newValue, forKey: "started") } }
    }

    /// True from the first time the person sees Plus with its price, however they got there.
    var sawPlus: Bool {
        get { UserDefaults.standard.bool(forKey: "sawPlus") }
        set { UserDefaults.standard.set(newValue, forKey: "sawPlus") }
    }
    /// Plus was open since the app started, so this is no time to ask for a rating too.
    var openedPlus = false
    /// Goes up each time the person finishes something: a photo that looks good, or a date that is done.
    private(set) var justFinished = 0
    var finishedCount: Int {
        get { UserDefaults.standard.integer(forKey: "finished") }
        set { UserDefaults.standard.set(newValue, forKey: "finished") }
    }
    var askedForRating: Bool {
        get { UserDefaults.standard.bool(forKey: "askedForRating") }
        set { UserDefaults.standard.set(newValue, forKey: "askedForRating") }
    }

    /// Apple's own rating question comes once, right after the third thing they finish. Never next to Plus or during a task.
    var mayAskForRating: Bool {
        started && !askedForRating && finishedCount >= 3 && !openedPlus && (sawPlus || setup.hasPlus)
            && draft == nil && !picksPhoto && !showsPlus
    }

    private func finishedSomething() {
        finishedCount += 1
        justFinished += 1
    }

    /// Marks a date as done. One that comes back moves to its next time.
    func finish(_ date: UUID) {
        if update({ $0.finish(date) }) { finishedSomething() }
    }

    /// They told us the widget is on their car screen.
    var worksInCar = false

    /// Plus opens by itself once ever, on the main screen, after the first widget is in place. Never while someone is busy.
    var mayShowPlusOnce: Bool {
        started && !sawPlus && !setup.hasPlus && path.isEmpty && draft == nil && !picksPhoto && !showsPlus
    }

    func hasPlacedWidget() async -> Bool {
        if worksInCar { return true }
        return await withCheckedContinuation { answer in
            WidgetCenter.shared.getCurrentConfigurations { result in
                answer.resume(returning: ((try? result.get()) ?? []).isEmpty == false)
            }
        }
    }

    init() { loadHero() }

    @discardableResult
    func update(_ change: (inout Setup) -> Void) -> Bool {
        var next = setup
        change(&next)
        guard next != setup else { return true }
        if next.hasPlus != setup.hasPlus || next.plusEnds != setup.plusEnds { trace("Plus \(next.hasPlus), ends \(String(describing: next.plusEnds))") }
        let photosChanged = next.shownPhotos != setup.shownPhotos
        setup = next
        if !next.hasPlus { justGotPlus = false }  // "Plus is on" must not stay after it ended
        let isSaved = Store.save(next)
        if !isSaved { couldNotSave = true }
        if photosChanged { loadHero() }
        WidgetCenter.shared.reloadAllTimelines()
        return isSaved
    }

    /// Starts or ends a drive or a parking spot. A widget may have changed it a moment ago, so it is read again first.
    @discardableResult
    func updateLive(_ change: (inout Live) -> Void) -> Bool {
        var live = Store.loadLive()
        change(&live)
        setup.live = live
        let isSaved = Store.save(live)
        if !isSaved { couldNotSave = true }
        WidgetCenter.shared.reloadAllTimelines()
        return isSaved
    }

    /// Someone may have tapped a widget while the app was away.
    func readLive() {
        let live = Store.loadLive()
        if live != setup.live { setup.live = live }
    }

    /// Plus with an end date stops on that date, also without a connection.
    func stopPlusIfOver() {
        update { setup in
            setup = setup.counted(at: .now)
            if !setup.hasPlus { setup.plusEnds = nil }
        }
    }

    /// Where the person changes a widget.
    func open(_ kind: WidgetKindID) {
        trace("open \(kind), path was \(path)")
        switch kind {
        case .photo: if setup.shownPhotos.isEmpty { picksPhoto = true } else { path = [.photos] }
        case .dates: path = setup.dates.isEmpty ? [.date(nil)] : [.dates]
        case .drive: path = [.drive]
        case .parking: path = [.parking]
        case .weather: path = [.weather]
        case .clock, .service: path = [.edit(kind)]
        }
    }

    func openPlus(for kind: WidgetKindID? = nil) {
        wanted = kind
        showsPlus = true
    }

    /// Goes back from a page. A second quick tap on a page that is already leaving does nothing.
    func leave(_ screen: Screen?) {
        if path.last == screen { path.removeLast() }
    }

    func plusBought() {
        justGotPlus = true
        showsPlus = false
        // A widget that is still empty can be filled in right away.
        if let wanted, wanted.needsPlus, setup.isUnset(wanted) { open(wanted) } else { path = [] }
    }

    /// Also when the app comes back, because the sky may have changed.
    func loadHero() {
        hero = setup.shownPhotos.first.flatMap { UIImage(contentsOfFile: Store.picture(of: $0, large: true).path) }
    }

    /// Gets a picked photo ready: fixes its size and tries to cut the car out.
    func prepare(_ data: Data) async -> DraftPhoto? { await photoMaker.prepare(data) }

    /// Opens a photo from the app again, maybe with another scene already chosen.
    func change(_ name: String, scene: Backdrop? = nil) async {
        guard var opened = await photoMaker.open(name) else { picksPhoto = true; return }
        if let scene, opened.cutout != nil {
            var look = opened.look ?? PhotoLook()
            look.scene = scene
            opened.look = look
        }
        draft = opened
    }

    /// The person's own car without its background, for previews. Nil before they add one.
    func cutout() async -> DraftPhoto? {
        guard let name = setup.shownPhotos.first, let opened = await photoMaker.open(name), opened.cutout != nil else { return nil }
        return opened
    }

    /// Adds a photo, or saves a changed one in its place. Without Plus it takes the place of the current one. False means it could not be saved.
    func addPhoto(_ draft: DraftPhoto, look: PhotoLook) async -> Bool {
        var skies: [DayPart: (small: Data, large: Data)] = [:]
        if look.scene == .sky, draft.cutout != nil {
            for part in DayPart.allCases {
                guard let small = await photoMaker.render(draft, look: look, side: PhotoMaker.widgetSide, part: part),
                      let large = await photoMaker.render(draft, look: look, side: PhotoMaker.appSide, part: part) else { return false }
                skies[part] = (small, large)
            }
        }
        guard let small = await photoMaker.render(draft, look: look, side: PhotoMaker.widgetSide),
              let large = await photoMaker.render(draft, look: look, side: PhotoMaker.appSide),
              let parts = await photoMaker.parts(of: draft, look: look),
              let name = try? Store.savePhoto(small, large: large, parts: parts, skies: skies) else { return false }
        let old = setup
        let isSaved = update { setup in
            if let saved = draft.saved, let place = setup.photos.firstIndex(of: saved) {
                setup.photos[place] = name
            } else if setup.hasPlus {
                setup.photos = Array(([name] + setup.photos).prefix(Setup.maxPhotos))
            } else {
                // Extra photos from before a refund stay on the phone.
                setup.photos = [name] + setup.photos.dropFirst()
            }
            setup.glow = look.glow
        }
        guard isSaved else {
            // The fitting screen says so. The photos they had stay as they were.
            setup = old
            couldNotSave = false
            loadHero()
            Store.deletePhoto(name)
            return false
        }
        for gone in old.photos where !setup.photos.contains(gone) { Store.deletePhoto(gone) }
        finishedSomething()
        return true
    }

    func removePhoto(_ name: String) {
        // First the files, because that makes room on a full phone.
        Store.deletePhoto(name)
        update { $0.photos.removeAll { $0 == name } }
    }

    var hasMadeSomething: Bool {
        !setup.photos.isEmpty || !setup.carName.isEmpty || !setup.dates.isEmpty || setup.service != nil || !setup.facts.isEmpty || setup.live != Live() || setup.weather != nil
    }

    /// Everything the person made. Plus stays on for people who pay.
    func deleteEverything() {
        setup.photos.forEach(Store.deletePhoto)
        update { $0 = Setup(hasPlus: $0.hasPlus, plusEnds: $0.plusEnds) }
        updateLive { $0 = Live() }
        Store.save(nil as Forecast?)
        readWeather()
    }
}

enum Screen: Hashable {
    case photos, edit(WidgetKindID, ClockStyle? = nil), dates, date(UUID?), weather, drive, parking, news, place, carGuide, phoneGuide, notShowing, settings, privacy
}

extension EnvironmentValues {
    /// The page this is, when it was reached through `AppModel.path`.
    @Entry var screen: Screen?
}

/// What the app did, in a file that `scripts/simulator.sh` fetches from the simulator. Does nothing in the real app.
func trace(_ words: @autoclosure () -> String) {
    #if DEBUG
    let file = URL.temporaryDirectory.appending(path: "trace.txt")
    let old = (try? String(contentsOf: file, encoding: .utf8)) ?? ""
    try? (old + "\(Date.now.formatted(.iso8601.time(includingFractionalSeconds: true))) \(words())\n").write(to: file, atomically: true, encoding: .utf8)
    #endif
}
