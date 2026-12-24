import SwiftUI

struct PlusView: View {
    @Environment(AppModel.self) private var model
    @Environment(Purchases.self) private var purchases
    @Environment(\.dismiss) private var dismiss
    @State private var showsPrivacy = false

    private var preview: Setup {
        var setup = model.setup
        setup.hasPlus = true
        return setup
    }

    var body: some View {
        @Bindable var purchases = purchases
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Color.clear.frame(height: 216)
                    .overlay(alignment: .leading) {
                        CarScreen(setup: preview, kinds: [.photo, .clock, .countdown, .name], height: 190).padding(.leading, 20)
                    }
                    .clipped()
                    .background { NightGlow().padding(.top, -140) }
                    .padding(.top, 44)
                Text("Fill the whole screen").font(.sora(30, .semibold, relativeTo: .largeTitle)).tracking(-1.2)
                    .minimumScaleFactor(0.7).lineLimit(2)
                    .accessibilityAddTraits(.isHeader).padding(.horizontal, 24).padding(.top, 16)
                CompareTable().padding(.horizontal, 24).padding(.top, 10)
                VStack(alignment: .leading, spacing: 5) {
                    Text("And something new every month").font(.sora(20, .semibold)).accessibilityAddTraits(.isHeader)
                    Text("1 scene for your car and 1 clock style").font(.sora(16)).foregroundStyle(Color.soft)
                }
                .padding(.horizontal, 24).padding(.top, 34)
                NextMonths().padding(.top, 14).padding(.bottom, 20)
            }
        }
        .scrollBounceBehavior(.basedOnSize)
        .safeAreaInset(edge: .bottom, spacing: 0) { buttons }
        .overlay(alignment: .topLeading) {
            Button { dismiss() } label: { RoundIcon(name: "xmark", fill: .ink, tint: .night) }
                .accessibilityLabel("Close").besideWindowButtons().padding(.leading, 20).padding(.top, 8)
        }
        .background(Color.night.ignoresSafeArea())
        .foregroundStyle(Color.ink)
        .disabled(purchases.busy)
        .overlay { if purchases.busy { ProgressView().controlSize(.large).tint(Color.ink) } }
        .task { await purchases.load() }
        .onChange(of: purchases.plus != nil, initial: true) { _, hasPrice in if hasPrice { model.sawPlus = true } }
        .onChange(of: model.setup.hasPlus) { _, isOn in if isOn { model.plusBought() } }
        .alert(purchases.message ?? "", isPresented: Binding(get: { purchases.message != nil }, set: { if !$0 { purchases.message = nil } })) {
            Button("OK") {}
        }
        .sheet(isPresented: $showsPrivacy) { NavigationStack { PrivacyView() }.textSizeLimit() }
        .textSizeLimit()
    }

    private var buttons: some View {
        VStack(spacing: 4) {
            if let plus = purchases.plus {
                (Text(plus.displayPrice).font(.sora(30, .bold, relativeTo: .title)) + Text(" a month").font(.sora(18, .semibold)))
                    .accessibilityIdentifier("price")
                Button("Start Plus") { Task { await purchases.buy() } }.buttonStyle(MainButton())
                    .accessibilityIdentifier("buy").padding(.top, 4)
                Text("Renews every month until you cancel.").font(.sora(15)).foregroundStyle(Color.soft).padding(.top, 8)
            } else if purchases.couldNotLoad {
                Text("The App Store could not be reached.").font(.sora(16)).foregroundStyle(Color.soft).padding(.bottom, 6)
                Button("Try again") { Task { await purchases.load() } }.buttonStyle(MainButton())
            } else {
                ProgressView().tint(Color.ink).frame(height: 100)
            }
            HStack {
                Button { Task { await purchases.restore() } } label: { small("Restore") }
                Spacer()
                Link(destination: Links.terms) { small("Terms") }
                Spacer()
                Button { showsPrivacy = true } label: { small("Privacy") }
            }
            .padding(.horizontal, 12)
        }
        .multilineTextAlignment(.center)
        .padding(.horizontal, 24).padding(.top, 12).background(Color.night)
    }

    /// Small words, but a full-size place to tap.
    private func small(_ title: LocalizedStringResource) -> some View {
        Text(title).font(.sora(15)).foregroundStyle(Color.soft).lineLimit(1).minimumScaleFactor(0.7)
            .frame(minWidth: 60, minHeight: 44).contentShape(.rect)
    }
}

private struct NightGlow: View {
    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(hex: 0x2A1690), .night], startPoint: .top, endPoint: .bottom)
            RadialGradient(colors: [Color(hex: 0xF01C8C).opacity(0.7), .clear], center: .init(x: 0.25, y: 0.6), startRadius: 0, endRadius: 260)
            RadialGradient(colors: [Color(hex: 0xFF7828).opacity(0.65), .clear], center: .init(x: 0.9, y: 0.55), startRadius: 0, endRadius: 230)
        }
        .mask(LinearGradient(stops: [.init(color: .black, location: 0.7), .init(color: .clear, location: 1)], startPoint: .top, endPoint: .bottom))
        .accessibilityHidden(true)
    }
}

private struct CompareTable: View {
    private let rows = [(String(localized: "Widgets"), "2", String(localized: "All 4")), (String(localized: "Your photos"), "1", "\(Setup.maxPhotos)"), (String(localized: "Scenes"), "1", "\(Backdrop.available.count)"),
                        (String(localized: "Clock styles"), "1", "\(ClockStyle.available.count)"), (String(localized: "Colors at once"), "1", String(localized: "One each")),
                        (String(localized: "New scene and clock"), String(localized: "None"), String(localized: "Monthly"))]
    var body: some View {
        VStack(spacing: 0) {
            line("", String(localized: "Free"), String(localized: "Plus"), isHead: true)
            ForEach(rows, id: \.0) { row in
                Color.line.frame(height: 1)
                line(row.0, row.1, row.2)
            }
        }
        .background(alignment: .trailing) {
            LinearGradient(colors: [Color(hex: 0x7A2CF0), Color(hex: 0xD81E78)], startPoint: .top, endPoint: .bottom)
                .frame(width: 96).clipShape(.rect(cornerRadius: 18))
        }
    }
    private func line(_ name: String, _ free: String, _ plus: String, isHead: Bool = false) -> some View {
        HStack(spacing: 0) {
            Text(name).font(.sora(16, .semibold)).lineLimit(2)
            Spacer(minLength: 4)
            Text(free).font(.sora(15, isHead ? .semibold : .regular)).foregroundStyle(Color.soft).frame(width: 64)
            Text(plus).font(.sora(15, .bold)).foregroundStyle(.white).frame(width: 96)
        }
        .lineLimit(1).minimumScaleFactor(0.7).frame(minHeight: 44)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(isHead ? "Free and Plus compared" : "\(name): free \(free), Plus \(plus)")
    }
}

/// The newest month and the next ones, exactly as they are already in the app.
private struct NextMonths: View {
    @Environment(AppModel.self) private var model
    @State private var car: DraftPhoto?

    var body: some View {
        let drops = [Drop.newest()].compactMap { $0 } + Drop.coming()
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                ForEach(drops) { drop in
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 6) {
                            SceneTile(scene: drop.scene, car: car, glow: model.setup.glow).frame(width: 92, height: 92).clipShape(.rect(cornerRadius: 20, style: .continuous))
                            ClockFace(date: .now, style: drop.clock, glow: model.setup.glow).frame(width: 92, height: 92).clipShape(.rect(cornerRadius: 20, style: .continuous))
                        }
                        Text(drop.isOut() ? "This month" : drop.monthName).font(.sora(15, .semibold))
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(drop.isOut() ? "This month" : drop.monthName): \(drop.scene.title) and the \(drop.clock.title) clock")
                }
            }
            .padding(.horizontal, 24)
        }
        .task { car = await model.cutout() }
    }
}
