import StoreKit
import SwiftUI

struct PlusView: View {
    static let terms = URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!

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
                Color.clear.frame(height: 250)
                    .overlay(alignment: .leading) {
                        CarScreen(setup: preview, kinds: [.photo, .clock, .countdown, .name], height: 220).padding(.leading, 20)
                    }
                    .clipped()
                    .background { NightGlow().padding(.top, -140) }
                    .padding(.top, 44)
                Text("Fill the whole screen").font(.sora(30, .semibold, relativeTo: .largeTitle)).tracking(-1.2)
                    .minimumScaleFactor(0.7).lineLimit(2)
                    .accessibilityAddTraits(.isHeader).padding(.horizontal, 24).padding(.top, 16)
                CompareTable().padding(.horizontal, 24).padding(.top, 10)
            }
        }
        .scrollBounceBehavior(.basedOnSize)
        .safeAreaInset(edge: .bottom, spacing: 0) { buttons }
        .overlay(alignment: .topLeading) {
            Button { dismiss() } label: { RoundIcon(name: "xmark", fill: .ink, tint: .night) }
                .accessibilityLabel("Close").padding(.leading, 20).padding(.top, 8)
        }
        .background(Color.night.ignoresSafeArea())
        .foregroundStyle(Color.ink)
        .disabled(purchases.busy)
        .overlay { if purchases.busy { ProgressView().controlSize(.large).tint(Color.ink) } }
        .task { await purchases.load() }
        .onChange(of: model.setup.hasPlus) { _, isOn in if isOn { model.plusBought() } }
        .alert(purchases.message ?? "", isPresented: Binding(get: { purchases.message != nil }, set: { if !$0 { purchases.message = nil } })) {
            Button("OK") {}
        }
        .sheet(isPresented: $showsPrivacy) { NavigationStack { PrivacyView() } }
    }

    private var buttons: some View {
        VStack(spacing: 4) {
            if let yearly = purchases.yearly, let forever = purchases.forever {
                Button("Get Plus for \(yearly.displayPrice) a year") { buy(yearly) }.buttonStyle(MainButton())
                    .accessibilityIdentifier("buy-yearly")
                Button("Or pay \(forever.displayPrice) once, yours for good") { buy(forever) }.buttonStyle(QuietButton())
                    .accessibilityIdentifier("buy-forever")
                Text("The yearly plan renews until you cancel.").font(.sora(14)).foregroundStyle(Color.soft)
            } else if purchases.couldNotLoad {
                Text("The App Store could not be reached.").font(.sora(16)).foregroundStyle(Color.soft).padding(.bottom, 6)
                Button("Try again") { Task { await purchases.load() } }.buttonStyle(MainButton())
            } else {
                ProgressView().tint(Color.ink).frame(height: 104)
            }
            HStack {
                Button("Restore") { Task { await purchases.restore() } }
                Spacer()
                Link("Terms", destination: Self.terms)
                Spacer()
                Button("Privacy") { showsPrivacy = true }
            }
            .font(.sora(15)).foregroundStyle(Color.soft).frame(minHeight: 44).padding(.horizontal, 12)
        }
        .multilineTextAlignment(.center)
        .padding(.horizontal, 24).padding(.top, 12).background(Color.night)
    }

    private func buy(_ product: Product) { Task { _ = await purchases.buy(product) } }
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
    private let rows = [("Widgets", "2", "All 4"), ("Your photos", "1", "\(Setup.maxPhotos)"), ("Clock styles", "1", "5"), ("Colors at once", "1", "One each")]
    var body: some View {
        VStack(spacing: 0) {
            line("", "Free", "Plus", isHead: true)
            ForEach(rows, id: \.0) { row in
                Color.line.frame(height: 1)
                line(row.0, row.1, row.2)
            }
        }
        .background(alignment: .trailing) {
            LinearGradient(colors: [Color(hex: 0x7A2CF0), Color(hex: 0xF02C8C)], startPoint: .top, endPoint: .bottom)
                .frame(width: 96).clipShape(.rect(cornerRadius: 18))
        }
    }
    private func line(_ name: String, _ free: String, _ plus: String, isHead: Bool = false) -> some View {
        HStack(spacing: 0) {
            Text(name).font(.sora(16, .semibold))
            Spacer(minLength: 4)
            Text(free).font(.sora(15, isHead ? .semibold : .regular)).foregroundStyle(Color.soft).frame(width: 64)
            Text(plus).font(.sora(15, .bold)).foregroundStyle(.white).frame(width: 96)
        }
        .lineLimit(1).minimumScaleFactor(0.7).frame(minHeight: 40)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(isHead ? "Free and Plus compared" : "\(name): free \(free), Plus \(plus)")
    }
}
