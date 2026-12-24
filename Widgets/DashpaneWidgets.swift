import SwiftUI
import WidgetKit

@main
struct DashpaneWidgets: WidgetBundle {
    var body: some Widget {
        PhotoWidget()
        ClockWidget()
        CountdownWidget()
        NameWidget()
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
        var setup = Store.load()
        // The widget gallery shows what the widget looks like, not a lock.
        if context.isPreview { setup.hasPlus = true }
        completion(FaceEntry(date: .now, setup: setup, isPreview: context.isPreview))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<FaceEntry>) -> Void) {
        let setup = Store.load()
        let (dates, next) = kind.updates(from: .now, setup: setup)
        let policy: TimelineReloadPolicy = if let next { .after(next) } else { .never }
        completion(Timeline(entries: dates.map { FaceEntry(date: $0, setup: setup) }, policy: policy))
    }
}

struct FaceView: View {
    let kind: WidgetKindID
    let entry: FaceEntry

    var body: some View {
        face
            .widgetURL(URL(string: "dashpane://\(kind.rawValue)"))
            .containerBackground(Color.widgetBack, for: .widget)
    }

    @ViewBuilder private var face: some View {
        let setup = entry.setup
        if setup.isLocked(kind) {
            PromptFace.locked(kind)
        } else if !entry.isPreview, setup.isUnset(kind) {
            PromptFace.unset(kind)
        } else {
            WidgetFace(kind: kind, setup: setup, date: entry.date)
        }
    }
}

private func faceConfiguration(_ kind: WidgetKindID, _ about: String) -> some WidgetConfiguration {
    StaticConfiguration(kind: kind.rawValue, provider: FaceProvider(kind: kind)) { FaceView(kind: kind, entry: $0) }
        .configurationDisplayName(kind.title)
        .description(about)
        .supportedFamilies([.systemSmall])
        .contentMarginsDisabled()
}

struct PhotoWidget: Widget {
    var body: some WidgetConfiguration { faceConfiguration(.photo, "Your car, full widget.") }
}
struct ClockWidget: Widget {
    var body: some WidgetConfiguration { faceConfiguration(.clock, "A clock in your glow color.") }
}
struct CountdownWidget: Widget {
    var body: some WidgetConfiguration { faceConfiguration(.countdown, "Days to your next trip. Part of Plus.") }
}
struct NameWidget: Widget {
    var body: some WidgetConfiguration { faceConfiguration(.name, "Your car’s name. Part of Plus.") }
}
