import SwiftUI

/// What Plus adds each month: what is here now, what came before and what comes next. Nothing is hidden.
struct NewsView: View {
    @Environment(AppModel.self) private var model
    @State private var car: DraftPhoto?

    private var newest: Drop? { Drop.newest() }
    private var earlier: [Drop] { Drop.all.filter { $0.isOut() && $0 != newest }.reversed() }

    var body: some View {
        Page {
            VStack(alignment: .leading, spacing: 26) {
                VStack(alignment: .leading, spacing: 8) {
                    Heading(text: "New every month")
                    Text("Plus gets a new scene for your car and a new clock style on the first of each month.")
                        .font(.sora(17)).lineSpacing(3).foregroundStyle(Color.soft)
                }
                if let newest { part("New this month", [newest]) }
                part("Coming", Drop.coming())
                part("Already here", earlier)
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
        VStack(alignment: .leading, spacing: 14) {
            if drop != newest { Text(drop.monthName).font(.sora(16, .semibold)).foregroundStyle(Color.soft) }
            HStack(alignment: .top, spacing: 14) {
                item(drop.scene.title, drop) { wear(drop.scene) } picture: { SceneTile(scene: drop.scene, car: car, glow: model.setup.glow) }
                item(String(localized: "\(drop.clock.title) clock"), drop) { model.path.append(.edit(.clock, drop.clock)) } picture: {
                    ClockFace(date: .now, style: drop.clock, glow: model.setup.glow(for: .clock))
                }
            }
        }
        .padding(16).background(Color.card, in: .rect(cornerRadius: 26))
    }

    @ViewBuilder private func item(_ name: String, _ drop: Drop, action: @escaping () -> Void, @ViewBuilder picture: () -> some View) -> some View {
        let tile = VStack(alignment: .leading, spacing: 10) {
            Color.clear.aspectRatio(1, contentMode: .fit).overlay { picture() }.clipShape(.rect(cornerRadius: 30, style: .continuous))
            Text(name).font(.sora(16, .semibold)).multilineTextAlignment(.leading)
            if drop.isOut() { Text("Try it").font(.sora(15, .semibold)).foregroundStyle(Glow.pink.color) }
        }
        .frame(maxWidth: .infinity, alignment: .leading).contentShape(.rect)
        .accessibilityElement(children: .ignore)
        if drop.isOut() {
            Button(action: action) { tile.accessibilityLabel("Try \(name)") }.buttonStyle(.plain)
        } else {
            tile.accessibilityLabel("\(name), coming in \(drop.monthName)")
        }
    }

    private func wear(_ scene: Backdrop) {
        guard let photo = model.setup.shownPhotos.first else { return model.picksPhoto = true }
        Task { await model.change(photo, scene: scene) }
    }
}

extension Drop {
    var monthName: String { month.date().formatted(.dateTime.month(.wide)) }
}

/// A scene with the person's own car in it, or the sample car.
struct SceneTile: View {
    let scene: Backdrop
    let car: DraftPhoto?
    let glow: Glow
    var body: some View {
        Canvas { context, size in
            context.withCGContext { PhotoScene.draw(car ?? Hero.sample, look: PhotoLook(scene: scene, glow: glow), in: $0, side: size.width) }
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
    }
}
