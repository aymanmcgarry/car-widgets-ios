import SwiftUI

struct HomeView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.layoutDirection) private var direction
    /// How far an iPad window's own buttons push the title aside. A scrolling page does not hear about them, so a spot behind it does.
    @State private var aside: CGFloat = 0

    private var setup: Setup { model.setup }
    private var hasPhoto: Bool { !setup.shownPhotos.isEmpty }
    private var title: String {
        if model.justGotPlus { return String(localized: "Plus is on") }
        return setup.carName.isEmpty ? String(localized: "Your widgets") : setup.carName
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                Hero(image: model.hero, glow: setup.glow).toTheSides(height: 300)
                    .overlay(alignment: .top) {
                        HStack {
                            Text(title).font(.sora(30, .semibold, relativeTo: .largeTitle)).tight(-1)
                                .lineLimit(1).minimumScaleFactor(0.6).accessibilityAddTraits(.isHeader)
                                .padding(.leading, aside)
                            Spacer()
                            Button { model.path = [.settings] } label: { RoundIcon(name: "slider.horizontal.3") }
                                .accessibilityLabel("Settings")
                        }
                        .padding(.horizontal, 26).padding(.top, 8)
                    }
                VStack(spacing: 0) {
                    ForEach(WidgetKindID.allCases) { kind in
                        if kind != .photo { Color.line.frame(height: 1) }
                        row(kind)
                    }
                    Color.line.frame(height: 1)
                    news(Drop.newest)
                }
                .padding(.horizontal, 24).padding(.top, -14)
            }
            .background(TopStaysTappable())
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            buttons.padding(.horizontal, 24).padding(.top, 10).padding(.bottom, 8).background(Color.night)
        }
        .background(alignment: .topLeading) {
            Color.clear.frame(width: 44, height: 44)
                .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { place in
                    // From right to left, the page starts on the right.
                    let start = direction == .leftToRight ? place.minX : (UIApplication.shared.window?.bounds.width ?? place.maxX) - place.maxX
                    aside = max(0, start - 26)
                }
                .besideWindowButtons().padding(.leading, 26).padding(.top, 8).accessibilityHidden(true)
        }
        .background(Color.night.ignoresSafeArea())
        .foregroundStyle(Color.ink)
    }

    private func row(_ kind: WidgetKindID) -> some View {
        Button {
            model.open(kind)
        } label: {
            HStack(spacing: 16) {
                tile(kind)
                VStack(alignment: .leading, spacing: 4) {
                    Text(kind.title).font(.sora(19, .semibold)).lineLimit(1).minimumScaleFactor(0.7)
                    Text(detail(kind)).font(.sora(15)).foregroundStyle(Color.soft)
                }
                Spacer(minLength: 4)
                Text(setup.hasPlus ? "On" : kind.needsPlus ? "Plus" : "Free").font(.sora(15, .semibold))
                    .foregroundStyle(setup.isLocked(kind) ? Glow.orange.color : Color.soft)
                Image(systemName: "chevron.forward").font(.system(size: 14, weight: .semibold)).foregroundStyle(Color.soft)
            }
            .multilineTextAlignment(.leading).padding(.vertical, 11).contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("row-\(kind.rawValue)")
    }

    private func news(_ drop: Drop) -> some View {
        Button { model.path = [.news] } label: {
            HStack(spacing: 16) {
                SceneTile(scene: drop.scene, car: nil, glow: setup.glow).frame(width: 78, height: 78).clipShape(.rect(cornerRadius: 17.5, style: .continuous))
                VStack(alignment: .leading, spacing: 4) {
                    Text("New in this version").font(.sora(19, .semibold)).lineLimit(1).minimumScaleFactor(0.7)
                    Text("\(drop.scene.title) and the \(drop.clock.title) clock").font(.sora(15)).foregroundStyle(Color.soft)
                }
                Spacer(minLength: 4)
                Image(systemName: "chevron.forward").font(.system(size: 14, weight: .semibold)).foregroundStyle(Color.soft)
            }
            .multilineTextAlignment(.leading).padding(.vertical, 11).contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("row-news")
    }

    /// Locked widgets still show what they would look like.
    @ViewBuilder private func tile(_ kind: WidgetKindID) -> some View {
        if !kind.needsPlus || setup.hasPlus, setup.isUnset(kind) {
            // An example here would look like a real deadline or a real mileage.
            Face { side in Image(systemName: "plus").font(.system(size: side * 0.2, weight: .semibold)) }
                .frame(width: 78, height: 78).clipShape(.rect(cornerRadius: 17.5, style: .continuous)).accessibilityHidden(true)
        } else {
            WidgetTile(kind: kind, setup: shown(kind), side: 78)
        }
    }

    private func shown(_ kind: WidgetKindID) -> Setup {
        var preview = setup
        if kind.needsPlus { preview.hasPlus = true }
        return preview
    }

    private func detail(_ kind: WidgetKindID) -> String {
        switch kind {
        case .photo:
            if !hasPhoto { return String(localized: "Add your car") }
            return setup.shownPhotos.count > 1 ? String(localized: "\(setup.shownPhotos.count) photos taking turns") : String(localized: "With the time, date and name")
        case .clock: return setup.shownClockStyle == .ring ? String(localized: "Fills through the day") : String(localized: "\(setup.shownClockStyle.title) style")
        case .dates: return setup.nextDate(at: .now)?.title ?? String(localized: "Add a date")
        case .drive:
            guard let start = setup.live.driveStart, setup.live.driven(at: .now) != nil else { return String(localized: "Says when to take a break") }
            return String(localized: "Driving since \(start.formatted(date: .omitted, time: .shortened))")
        case .parking:
            if !setup.live.spot.isEmpty { return setup.live.spot }
            guard let ends = setup.live.meter(at: .now) else { return String(localized: "Your spot and the meter") }
            return String(localized: "Until \(ends.formatted(date: .omitted, time: .shortened))")
        case .service:
            guard let note = setup.service, !setup.isLocked(kind) else { return String(localized: "Next service, tires, fuel and height") }
            return note.title.isEmpty ? String(localized: "Oil change") : note.title
        case .weather:
            guard !setup.isLocked(kind), let words = setup.weather?.words(at: .now) else { return String(localized: "Your car in the rain or the sun") }
            return words
        }
    }

    @ViewBuilder private var buttons: some View {
        if model.justGotPlus {
            Button("Add \(model.wanted?.title ?? String(localized: "them")) to my screen") { model.path = [.place] }.buttonStyle(MainButton())
        } else if hasPhoto {
            Button("Add to my car or phone") { model.path = [.place] }.buttonStyle(MainButton())
        } else {
            HStack(spacing: 12) {
                Button("Add photo") { model.picksPhoto = true }.buttonStyle(MainButton())
                Button("Use the clock") { model.path = [.place] }
                    .buttonStyle(MainButton(fill: Color(hex: 0x2F2678), text: .ink))
            }
        }
    }
}
