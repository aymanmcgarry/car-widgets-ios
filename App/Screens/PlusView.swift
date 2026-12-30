import StoreKit
import SwiftUI

struct PlusView: View {
    @Environment(AppModel.self) private var model
    @Environment(Purchases.self) private var purchases
    @Environment(\.dismiss) private var dismiss
    @State private var showsPrivacy = false
    @State private var isScrolled = false
    /// On a small iPhone the picture is smaller, so more of the table shows above the prices.
    @State private var isShort = false

    private var preview: Setup {
        var setup = model.setup
        setup.hasPlus = true
        return setup
    }

    var body: some View {
        @Bindable var purchases = purchases
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Color.clear.frame(height: isShort ? 150 : 216)
                    .overlay(alignment: .leading) {
                        CarScreen(setup: preview, kinds: [.photo, .clock, .weather, .service], height: isShort ? 128 : 190).padding(.leading, isShort ? 76 : 20)
                    }
                    .clipped()
                    .background { NightGlow().padding(.top, -140).ignoresSafeArea(.container, edges: .horizontal) }
                    .padding(.top, isShort ? 8 : 44)
                Text("Fill the whole screen").font(.sora(30, .semibold, relativeTo: .largeTitle)).tight(-1.2)
                    .minimumScaleFactor(0.7).lineLimit(2)
                    .accessibilityAddTraits(.isHeader).padding(.horizontal, 24).padding(.top, 16)
                CompareTable().padding(.horizontal, 24).padding(.top, 10)
                VStack(alignment: .leading, spacing: 5) {
                    Text("And something new every month").font(.sora(20, .semibold)).accessibilityAddTraits(.isHeader)
                    Text("1 scene for your car and 1 clock style").font(.sora(16)).foregroundStyle(Color.soft)
                }
                .padding(.horizontal, 24).padding(.top, 34)
                NewestThings().padding(.top, 14).padding(.bottom, 20)
            }
            .background(TopStaysTappable())
        }
        .scrollBounceBehavior(.basedOnSize)
        .onScrollGeometryChange(for: Bool.self) { $0.contentOffset.y + $0.contentInsets.top > 20 } action: { _, now in isScrolled = now }
        .safeAreaInset(edge: .bottom, spacing: 0) { buttons }
        .overlay(alignment: .top) {
            // Once the page moves, its words pass behind the clock and the close button.
            VStack(spacing: 0) {
                Color.clear.frame(height: 50).background(Color.night, ignoresSafeAreaEdges: .top)
                LinearGradient(colors: [.night, .night.opacity(0)], startPoint: .top, endPoint: .bottom).frame(height: 14)
            }
            .opacity(isScrolled ? 1 : 0).animation(.easeOut(duration: 0.2), value: isScrolled)
            .allowsHitTesting(false).accessibilityHidden(true)
        }
        .background(Color.night.ignoresSafeArea())
        .onGeometryChange(for: Bool.self) { $0.size.height < 700 } action: { isShort = $0 }
        .foregroundStyle(Color.ink)
        .disabled(purchases.busy)
        .overlay { if purchases.busy { ProgressView().controlSize(.large).tint(Color.ink) } }
        // Close works while Apple is asked too. If no answer ever comes, nobody is stuck here.
        .overlay(alignment: .topLeading) {
            Button { dismiss() } label: { RoundIcon(name: "xmark", fill: .ink, tint: .night) }
                .accessibilityLabel("Close").besideWindowButtons().padding(.leading, 20).padding(.top, 8)
        }
        .task { await purchases.load() }
        .onAppear { model.openedPlus = true }
        .onChange(of: !purchases.plans.isEmpty, initial: true) { _, hasPrice in if hasPrice { model.sawPlus = true } }
        .onChange(of: model.setup.hasPlus) { _, isOn in if isOn { model.plusBought() } }
        .alert(purchases.message ?? "", isPresented: Binding(get: { purchases.message != nil }, set: { if !$0 { purchases.message = nil } })) {
            Button("OK") {}
        }
        .sheet(isPresented: $showsPrivacy) { NavigationStack { PrivacyView() }.textSizeLimit() }
        .textSizeLimit()
    }

    private var buttons: some View {
        VStack(spacing: 4) {
            if let chosen = purchases.chosen {
                HStack(spacing: 10) { ForEach(purchases.plans) { plan($0, isChosen: $0.id == chosen.id) } }
                Button { Task { await purchases.buy() } } label: {
                    chosen.isYearly ? Text("Subscribe for \(chosen.displayPrice) a year") : Text("Subscribe for \(chosen.displayPrice) a month")
                }
                .buttonStyle(MainButton()).accessibilityIdentifier("buy").padding(.top, 10)
                (chosen.isYearly ? Text("Renews every year until you cancel.") : Text("Renews every month until you cancel."))
                    .font(.sora(15)).foregroundStyle(Color.soft).padding(.top, 8)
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

    /// The full price that Apple charges, in large type.
    private func plan(_ plan: Product, isChosen: Bool) -> some View {
        Button { purchases.chosenID = plan.id } label: {
            VStack(spacing: 0) {
                Text(plan.displayPrice).font(.sora(26, .bold, relativeTo: .title))
                (plan.isYearly ? Text("a year") : Text("a month")).font(.sora(16, .semibold))
            }
            .lineLimit(1).minimumScaleFactor(0.6)
            .padding(.horizontal, 8).frame(maxWidth: .infinity, minHeight: 72)
            .background(Color.card, in: .rect(cornerRadius: 18))
            .overlay { RoundedRectangle(cornerRadius: 18).strokeBorder(isChosen ? Glow.pink.color : Color.line, lineWidth: isChosen ? 3 : 1) }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isChosen ? [.isButton, .isSelected] : .isButton)
        .accessibilityIdentifier(plan.isYearly ? "yearly" : "monthly")
    }

    /// Small words, but a full-size place to tap.
    private func small(_ title: LocalizedStringResource) -> some View {
        Text(title).font(.sora(15)).foregroundStyle(Color.soft).lineLimit(1).minimumScaleFactor(0.7)
            .frame(minWidth: 60, minHeight: 44).contentShape(.rect)
    }
}

private extension Product {
    var isYearly: Bool { subscription?.subscriptionPeriod.unit == .year }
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
    private let rows: [(String, String, String)] = [(String(localized: "Widgets"), digits(WidgetKindID.allCases.filter { !$0.needsPlus }.count), String(localized: "All \(WidgetKindID.allCases.count)")), (String(localized: "Your photos"), digits(1), digits(Setup.maxPhotos)), (String(localized: "Dates to remember"), digits(1), digits(Setup.maxDates)),
                        (String(localized: "Scenes"), digits(Backdrop.allCases.filter { !$0.needsPlus }.count), digits(Backdrop.allCases.count)),
                        (String(localized: "Clock styles"), digits(1), digits(ClockStyle.allCases.count)), (String(localized: "Colors at once"), digits(1), String(localized: "One each")),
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
            LinearGradient(colors: [Color(hex: 0x5A1FC8), Color(hex: 0xA0114F)], startPoint: .top, endPoint: .bottom)
                .frame(width: 96).clipShape(.rect(cornerRadius: 18))
        }
    }
    private func line(_ name: String, _ free: String, _ plus: String, isHead: Bool = false) -> some View {
        HStack(spacing: 0) {
            Text(name).font(.sora(16, .semibold)).lineLimit(2)
            Spacer(minLength: 4)
            Text(free).font(.sora(15, isHead ? .semibold : .regular)).foregroundStyle(Color.soft).padding(.horizontal, 4).frame(width: 64)
            Text(plus).font(.sora(15, .bold)).foregroundStyle(.white).padding(.horizontal, 8).frame(width: 96)
        }
        .lineLimit(1).minimumScaleFactor(0.7).frame(minHeight: 44)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(isHead ? "Free and Plus compared" : "\(name): free \(free), Plus \(plus)")
    }
}

/// What the monthly updates brought so far.
private struct NewestThings: View {
    @Environment(AppModel.self) private var model
    @State private var car: DraftPhoto?

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                ForEach(Drop.all) { drop in
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 6) {
                            SceneTile(scene: drop.scene, car: car, glow: model.setup.glow).frame(width: 92, height: 92).clipShape(.rect(cornerRadius: 20, style: .continuous))
                            ClockFace(date: .now, style: drop.clock, glow: model.setup.glow).frame(width: 92, height: 92).clipShape(.rect(cornerRadius: 20, style: .continuous))
                        }
                        .accessibilityHidden(true)
                        Text(drop.scene.title).font(.sora(15, .semibold))
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(drop.scene.title) and the \(drop.clock.title) clock")
                    .accessibilityIdentifier("newest")
                }
            }
            .padding(.horizontal, 24)
        }
        .task { car = await model.cutout() }
    }
}
