import SwiftUI

struct PhotosView: View {
    @Environment(AppModel.self) private var model
    @State private var removing: String?

    private var setup: Setup { model.setup }
    private var isFull: Bool { setup.photos.count >= Setup.maxPhotos }

    var body: some View {
        Page(title: String(localized: "Photo")) {
            if setup.hasPlus {
                VStack(alignment: .leading, spacing: 18) {
                    WidgetTile(kind: .photo, setup: setup, side: 200).frame(maxWidth: .infinity)
                    words
                    Text(setup.photos.count > 1 ? "Your photos take turns, one an hour." : "Add more and they take turns, one an hour.")
                        .font(.sora(17)).foregroundStyle(Color.soft)
                    Text("Tap a photo to change its scene or fit.").font(.sora(15)).foregroundStyle(Color.soft)
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 14), count: 2), spacing: 14) {
                        ForEach(setup.photos, id: \.self) { photo($0) }
                    }
                }
                .padding(.top, 10)
            } else {
                VStack(spacing: 26) {
                    WidgetTile(kind: .photo, setup: setup, side: 260)
                        .shadow(color: setup.glow.color.opacity(0.4), radius: 34).padding(.top, 34)
                    if let photo = setup.shownPhotos.first {
                        Button("Change the scene or fit") { Task { await model.change(photo) } }.buttonStyle(QuietButton())
                    }
                    words
                    Button { model.openPlus(for: .photo) } label: {
                        HStack(spacing: 12) {
                            VStack(alignment: .leading, spacing: 3) {
                                Text("Add up to \(Setup.maxPhotos) photos").font(.sora(17, .semibold))
                                Text("They take turns, one an hour").font(.sora(15)).foregroundStyle(Color.soft)
                            }
                            Spacer()
                            Text("Plus").font(.sora(15, .semibold)).foregroundStyle(Glow.orange.color)
                            Image(systemName: "chevron.forward").font(.system(size: 14, weight: .semibold)).foregroundStyle(Color.soft)
                        }
                        .multilineTextAlignment(.leading).padding(18)
                        .background(Color.card, in: .rect(cornerRadius: 22)).contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                }
                .frame(maxWidth: .infinity)
            }
        } footer: {
            Button(setup.hasPlus ? (isFull ? "All \(Setup.maxPhotos) photos added" : "Add a photo") : "Change photo") { model.picksPhoto = true }
                .buttonStyle(MainButton()).disabled(setup.hasPlus && isFull)
        }
        .alert("Remove this photo from your widget?", isPresented: Binding(get: { removing != nil }, set: { if !$0 { removing = nil } })) {
            Button("Remove photo", role: .destructive) {
                if let removing { model.removePhoto(removing) }
                if setup.photos.isEmpty { model.path = [] }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("The one in your photo library stays.")
        }
    }

    /// The way to the page with the time, the date and the name.
    private var words: some View {
        Button { model.path.append(.edit(.photo)) } label: {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Time, date and name").font(.sora(17, .semibold))
                    Text("Choose what stands on your photo").font(.sora(15)).foregroundStyle(Color.soft)
                }
                Spacer()
                Image(systemName: "chevron.forward").font(.system(size: 14, weight: .semibold)).foregroundStyle(Color.soft)
            }
            .multilineTextAlignment(.leading).padding(18)
            .background(Color.card, in: .rect(cornerRadius: 22)).contentShape(.rect)
        }
        .buttonStyle(.plain)
    }

    private func photo(_ name: String) -> some View {
        Color.card.aspectRatio(1, contentMode: .fit)
            .overlay { PhotoFace(image: UIImage(contentsOfFile: Store.picture(of: name).path)) }
            .clipShape(.rect(cornerRadius: 34, style: .continuous))
            .onTapGesture { Task { await model.change(name) } }
            .accessibilityAddTraits(.isButton)
            .overlay(alignment: .topTrailing) {
                Button { removing = name } label: {
                    Image(systemName: "xmark").font(.system(size: 13, weight: .bold)).foregroundStyle(Color.ink)
                        .frame(width: 30, height: 30).background(Color.night.opacity(0.75), in: .circle)
                        .frame(width: 48, height: 48).contentShape(.rect)
                }
                .accessibilityLabel("Remove photo")
            }
    }
}
