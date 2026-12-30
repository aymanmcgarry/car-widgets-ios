import SwiftUI
import WidgetKit

@main
struct CarglanceWidgets: WidgetBundle {
    var body: some Widget {
        PhotoWidget()
        ClockWidget()
        DatesWidget()
        WeatherWidget()
        DriveWidget()
        ParkingWidget()
        ServiceWidget()
    }
}

struct FaceEntry: TimelineEntry {
    let date: Date
    let setup: Setup
    var isPreview = false
}

struct FaceProvider: TimelineProvider {
    let kind: WidgetKindID

    func placeholder(in context: Context) -> FaceEntry { FaceEntry(date: .now, setup: Setup(), isPreview: true) }

    func getSnapshot(in context: Context, completion: @escaping (FaceEntry) -> Void) {
        var setup = Store.load().counted(at: .now)
        // The widget gallery shows what the widget looks like, not an empty one.
        if context.isPreview { (setup.hasPlus, setup.plusEnds) = (true, nil) }
        completion(FaceEntry(date: .now, setup: setup, isPreview: context.isPreview))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<FaceEntry>) -> Void) {
        Task {
            if kind == .weather, Store.load().counted(at: .now).hasPlus, Store.loadWeather() != nil {
                // Without a new answer the last hours it gave still count.
                _ = await WeatherCheck.refresh(at: WeatherCheck.placeForWidget())
            }
            let setup = Store.load().counted(at: .now)
            let (dates, next) = kind.updates(from: .now, setup: setup)
            let policy: TimelineReloadPolicy = if let next { .after(next) } else { .never }
            completion(Timeline(entries: dates.map { FaceEntry(date: $0, setup: setup) }, policy: policy))
        }
    }
}

struct FaceView: View {
    let kind: WidgetKindID
    let entry: FaceEntry

    var body: some View {
        face
            .widgetURL(URL(string: "carglance://\(kind.rawValue)"))
            .containerBackground(Color.widgetBack, for: .widget)
    }

    @ViewBuilder private var face: some View {
        let setup = entry.setup.counted(at: entry.date)
        if setup.isLocked(kind) || (!entry.isPreview && setup.isUnset(kind)) {
            PromptFace(kind: kind, isLocked: setup.isLocked(kind))
        } else {
            WidgetFace(kind: kind, setup: setup, date: entry.date, taps: !entry.isPreview)
        }
    }
}

private func faceConfiguration(_ kind: WidgetKindID, _ about: LocalizedStringResource) -> some WidgetConfiguration {
    StaticConfiguration(kind: kind.rawValue, provider: FaceProvider(kind: kind)) { FaceView(kind: kind, entry: $0) }
        .configurationDisplayName(kind.title)
        .description(Text(about))
        .supportedFamilies([.systemSmall])
        .contentMarginsDisabled()
}

struct PhotoWidget: Widget {
    var body: some WidgetConfiguration { faceConfiguration(.photo, "Your car, with the time, the date and its name.") }
}
struct ClockWidget: Widget {
    var body: some WidgetConfiguration { faceConfiguration(.clock, "A clock in your glow color.") }
}
struct DatesWidget: Widget {
    var body: some WidgetConfiguration { faceConfiguration(.dates, "What is due next for your car.") }
}
struct DriveWidget: Widget {
    var body: some WidgetConfiguration { faceConfiguration(.drive, "How long you have been driving, and when to take a break.") }
}
struct ParkingWidget: Widget {
    var body: some WidgetConfiguration { faceConfiguration(.parking, "Where you parked and the time left on the meter.") }
}
struct ServiceWidget: Widget {
    var body: some WidgetConfiguration { faceConfiguration(.service, "Your next service, tire pressure, fuel and height.") }
}
struct WeatherWidget: Widget {
    var body: some WidgetConfiguration { faceConfiguration(.weather, "Your car in the weather outside.") }
}
