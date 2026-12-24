import SwiftUI

struct HomeView: View {
    @Environment(AppModel.self) private var model

    private var setup: Setup { model.setup }
    private var hasPhoto: Bool { !setup.shownPhotos.isEmpty }
    private var title: String {
        if model.justGotPlus { return String(localized: "Plus is on") }
        return setup.carName.isEmpty ? String(localized: "Your widgets") : setup.carName
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                Hero(image: model.hero, glow: setup.glow).frame(height: 300)
                    .overlay(alignment: .top) {
                        HStack {
                            Text(title).font(.sora(30, .semibold, relativeTo: .largeTitle)).tracking(-1)
                                .lineLimit(1).minimumScaleFactor(0.6).accessibilityAddTraits(.isHeader)
                                .besideWindowButtons()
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
                    if let drop = Drop.newest() ?? Drop.coming().first {
                        Color.line.frame(height: 1)
                        news(drop)
                    }
                }
                .padding(.horizontal, 24).padding(.top, -14)
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            buttons.padding(.horizontal, 24).padding(.top, 10).padding(.bottom, 8).background(Color.night)
        }
        .background(Color.night.ignoresSafeArea())
        .foregroundStyle(Color.ink)
    }

    private func row(_ kind: WidgetKindID) -> some View {
        Button {
            if kind == .photo {
                if hasPhoto { model.path = [.photos] } else { model.picksPhoto = true }
            } else {
                model.path = [.edit(kind)]
            }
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
                Image(systemName: "chevron.right").font(.system(size: 14, weight: .semibold)).foregroundStyle(Color.soft)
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
                    Text(drop.isOut() ? "New this month" : "Coming in \(drop.monthName)").font(.sora(19, .semibold)).lineLimit(1).minimumScaleFactor(0.7)
                    Text("\(drop.scene.title) and the \(drop.clock.title) clock").font(.sora(15)).foregroundStyle(Color.soft)
                }
                Spacer(minLength: 4)
                Image(systemName: "chevron.right").font(.system(size: 14, weight: .semibold)).foregroundStyle(Color.soft)
            }
            .multilineTextAlignment(.leading).padding(.vertical, 11).contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("row-news")
    }

    /// Locked widgets still show what they would look like.
    private func tile(_ kind: WidgetKindID) -> some View {
        var preview = setup
        if kind.needsPlus { preview.hasPlus = true }
        return WidgetTile(kind: kind, setup: preview, side: 78)
    }

    private func detail(_ kind: WidgetKindID) -> String {
        switch kind {
        case .photo:
            if !hasPhoto { return String(localized: "Add your car") }
            return setup.shownPhotos.count > 1 ? String(localized: "\(setup.shownPhotos.count) photos taking turns") : String(localized: "Your car, full widget")
        case .clock: return setup.shownClockStyle == .ring ? String(localized: "Fills through the day") : String(localized: "\(setup.shownClockStyle.title) style")
        case .countdown: return setup.countdownDate == nil ? String(localized: "Days to go") : setup.countdownTitle
        case .name: return setup.carName.isEmpty ? String(localized: "Name your car") : setup.carName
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
