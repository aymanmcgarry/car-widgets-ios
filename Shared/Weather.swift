import CoreLocation
import WeatherKit

/// Gets the weather from Apple and keeps it on the phone. Nothing else in the app uses a place or a connection.
enum WeatherCheck {
    /// Apple's own page about where its weather comes from. Apple asks for this link next to the weather.
    static let sources = URL(string: "https://developer.apple.com/weatherkit/data-source-attribution/")!

    /// Asks Apple. The tests put their own answer here, because the simulator gets none.
    static var ask: (CLLocation) async throws -> [Forecast.Hour] = { place in
        let (now, hours) = try await WeatherService.shared.weather(for: place, including: .current, .hourly)
        let start = Date.now.addingTimeInterval(-3600)
        var list = hours.forecast.filter { $0.date > start }.prefix(18).map {
            Forecast.Hour(start: $0.date, celsius: $0.temperature.converted(to: .celsius).value, sky: Forecast.Sky($0.condition))
        }
        if !list.isEmpty {
            // What it is like right now is better known than the forecast for this hour.
            (list[0].celsius, list[0].sky) = (now.temperature.converted(to: .celsius).value, Forecast.Sky(now.condition))
        }
        return list
    }

    /// Brings the weather up to date when it is old, or when the car is somewhere else. False when Apple gave no answer.
    static func refresh(at place: CLLocation?, now: Date = .now) async -> Bool {
        let last = Store.loadWeather()
        guard let place = place ?? last.map({ CLLocation(latitude: $0.latitude, longitude: $0.longitude) }) else { return false }
        if let last {
            let away = place.distance(from: CLLocation(latitude: last.latitude, longitude: last.longitude))
            if !last.isOld(at: now, metersAway: away) { return true }
        }
        // About a kilometer is close enough for the weather. Apple gets no more than that, also when someone allows the exact place.
        func rough(_ degrees: Double) -> Double { (degrees * 100).rounded() / 100 }
        let about = CLLocation(latitude: rough(place.coordinate.latitude), longitude: rough(place.coordinate.longitude))
        guard let hours = try? await ask(about), !hours.isEmpty else { return false }
        Store.save(Forecast(checked: now, latitude: about.coordinate.latitude, longitude: about.coordinate.longitude, hours: hours))
        return true
    }

    /// For the widget. The app has asked for permission before.
    @MainActor static func placeForWidget() -> CLLocation? {
        let manager = CLLocationManager()
        return manager.isAuthorizedForWidgetUpdates ? manager.location : nil
    }
}

extension Forecast.Sky {
    init(_ condition: WeatherCondition) {
        self = switch condition {
        case .clear, .mostlyClear, .hot, .frigid, .breezy, .windy: .clear
        case .partlyCloudy, .mostlyCloudy, .cloudy: .clouds
        case .foggy, .haze, .smoky, .blowingDust: .fog
        case .drizzle, .rain, .heavyRain, .sunShowers, .freezingDrizzle, .freezingRain, .hail: .rain
        case .snow, .heavySnow, .flurries, .sunFlurries, .sleet, .wintryMix, .blowingSnow, .blizzard: .snow
        case .thunderstorms, .isolatedThunderstorms, .scatteredThunderstorms, .strongStorms, .tropicalStorm, .hurricane: .storm
        @unknown default: .clouds
        }
    }
}
