import SwiftUI
import WidgetKit

@main
struct DashpaneWidgets: WidgetBundle {
    var body: some Widget {
        PhotoWidget()
    }
}

struct PhotoEntry: TimelineEntry {
    let date: Date
    let image: UIImage?
}

struct PhotoProvider: TimelineProvider {
    private func entry() -> PhotoEntry {
        PhotoEntry(date: .now, image: UIImage(contentsOfFile: Store.photoURL("main").path))
    }
    func placeholder(in context: Context) -> PhotoEntry { entry() }
    func getSnapshot(in context: Context, completion: @escaping (PhotoEntry) -> Void) { completion(entry()) }
    func getTimeline(in context: Context, completion: @escaping (Timeline<PhotoEntry>) -> Void) {
        completion(Timeline(entries: [entry()], policy: .never))
    }
}

struct PhotoWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "photo", provider: PhotoProvider()) { entry in
            // The car screen removes a widget's background, so the photo is drawn as content.
            GeometryReader { box in
                if let image = entry.image {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .frame(width: box.size.width, height: box.size.height)
                        .clipped()
                } else {
                    Color.indigo.overlay(Image(systemName: "car.fill").foregroundStyle(.white))
                }
            }
            .containerBackground(.black, for: .widget)
        }
        .configurationDisplayName("Photo")
        .description("Your car, full widget.")
        .supportedFamilies([.systemSmall])
        .contentMarginsDisabled()
    }
}
