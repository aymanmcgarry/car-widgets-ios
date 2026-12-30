import SwiftUI

/// What the monthly updates brought to Plus. Only what is in this version.
struct NewsView: View {
    @Environment(AppModel.self) private var model
    @State private var car: DraftPhoto?

    var body: some View {
        Page {
            VStack(alignment: .leading, spacing: 26) {
                VStack(alignment: .leading, spacing: 8) {
                    Heading(text: "New every month")
                    Text("Plus gets a new scene for your car and a new clock style every month, in an app update.")
                        .font(.sora(17)).lineSpacing(3).foregroundStyle(Color.soft)
                }
                part("New in this version", [Drop.newest])
                part("Already here", Array(Drop.all.dropFirst()))
            }
        } footer: { EmptyView() }
        .task { car = await model.cutout() }
    }

    @ViewBuilder private func part(_ title: LocalizedStringResource, _ drops: [Drop]) -> some View {
        if !drops.isEmpty {
            VStack(alignment: .leading, spacing: 14) {
                Text(title).font(.sora(20, .semibold)).accessibilityAddTraits(.isHeader)
                ForEach(drops) { row($0) }
            }
        }
    }

    private func row(_ drop: Drop) -> some View {
        HStack(alignment: .top, spacing: 14) {
            item(drop.scene.title) { wear(drop.scene) } picture: { SceneTile(scene: drop.scene, car: car, glow: model.setup.glow) }
            item(String(localized: "\(drop.clock.title) clock")) { model.path.append(.edit(.clock, drop.clock)) } picture: {
                ClockFace(date: .now, style: drop.clock, glow: model.setup.glow(for: .clock))
            }
        }
        .padding(16).background(Color.card, in: .rect(cornerRadius: 26))
    }

    private func item(_ name: String, action: @escaping () -> Void, @ViewBuilder picture: () -> some View) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 10) {
                Color.clear.aspectRatio(1, contentMode: .fit).overlay { picture() }.clipShape(.rect(cornerRadius: 30, style: .continuous))
                Text(name).font(.sora(16, .semibold)).multilineTextAlignment(.leading)
                Text("Try it").font(.sora(15, .semibold)).foregroundStyle(Glow.pink.color)
            }
            .frame(maxWidth: .infinity, alignment: .leading).contentShape(.rect)
            .accessibilityElement(children: .ignore).accessibilityLabel("Try \(name)")
        }
        .buttonStyle(.plain)
    }

    private func wear(_ scene: Backdrop) {
        guard let photo = model.setup.shownPhotos.first else { return model.picksPhoto = true }
        Task { await model.change(photo, scene: scene) }
    }
}

/// A scene with the person's own car in it, or the sample car.
struct SceneTile: View {
    let scene: Backdrop
    let car: DraftPhoto?
    let glow: Glow
    var view: CarView?
    var body: some View {
        Canvas { context, size in
            context.withCGContext { PhotoScene.draw(car ?? Hero.sample, look: PhotoLook(scene: scene, glow: glow, view: view), in: $0, side: size.width) }
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
    }
}
