import CoreLocation

/// Asks where the phone is, once, for the weather. A rough place is enough.
@MainActor
final class Locator: NSObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    private var asked: CheckedContinuation<Void, Never>?
    private var found: CheckedContinuation<CLLocation?, Never>?

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyReduced
    }

    var isDenied: Bool { manager.authorizationStatus == .denied || manager.authorizationStatus == .restricted }
    var isAllowed: Bool { manager.authorizationStatus == .authorizedWhenInUse || manager.authorizationStatus == .authorizedAlways }

    /// Shows Apple's question the first time.
    func ask() async {
        guard manager.authorizationStatus == .notDetermined, asked == nil else { return }
        await withCheckedContinuation { asked = $0; manager.requestWhenInUseAuthorization() }
    }

    func place() async -> CLLocation? {
        guard isAllowed, found == nil else { return manager.location }
        return await withCheckedContinuation { found = $0; manager.requestLocation() }
    }

    private func answer(_ place: CLLocation?) {
        found?.resume(returning: place)
        found = nil
    }

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        guard manager.authorizationStatus != .notDetermined else { return }
        MainActor.assumeIsolated { asked?.resume(); asked = nil }
    }
    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations places: [CLLocation]) {
        MainActor.assumeIsolated { answer(places.last) }
    }
    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: any Error) {
        MainActor.assumeIsolated { answer(manager.location) }
    }
}
