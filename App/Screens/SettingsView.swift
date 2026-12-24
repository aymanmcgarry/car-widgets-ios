import StoreKit
import SwiftUI

struct SettingsView: View {
    @Environment(AppModel.self) private var model
    @Environment(Purchases.self) private var purchases
    @Environment(\.openURL) private var openURL
    @State private var asksToDelete = false
    @State private var managesPlan = false

    private var plan: String {
        guard model.setup.hasPlus else { return "Free" }
        return purchases.plan == .yearly ? "Plus, yearly" : "Plus"
    }
    private var photoCount: Int { model.setup.photos.count }

    var body: some View {
        @Bindable var purchases = purchases
        Page {
            VStack(alignment: .leading, spacing: 16) {
                Heading(text: "Settings").padding(.bottom, 6)
                group {
                    HStack {
                        Text("Your plan")
                        Spacer()
                        Text(plan).foregroundStyle(Color.soft)
                    }
                    .frame(minHeight: 54).accessibilityElement(children: .combine)
                    if !model.setup.hasPlus { divider; row("Get Plus") { model.openPlus() } }
                    if purchases.plan == .yearly { divider; row("Change or cancel plan") { managesPlan = true } }
                    divider
                    row("Restore purchase") { Task { await purchases.restore() } }
                }
                group {
                    row("Help with car setup") { model.path.append(.carGuide) }
                    if let support = Links.support { divider; row("Email us") { openURL(support) } }
                }
                group {
                    row("Privacy") { model.path.append(.privacy) }
                    divider
                    row("Terms") { openURL(Links.terms) }
                }
                if photoCount > 0 {
                    group {
                        Button { asksToDelete = true } label: {
                            Text(photoCount == 1 ? "Delete my photo" : "Delete my photos").foregroundStyle(Glow.pink.color)
                                .frame(maxWidth: .infinity, minHeight: 54, alignment: .leading).contentShape(.rect)
                        }
                    }
                }
                Text("No account, no ads, no tracking. Everything is saved on this phone.")
                    .font(.sora(15)).lineSpacing(3).foregroundStyle(Color.soft).padding(.horizontal, 6)
            }
        } footer: { EmptyView() }
        .disabled(purchases.busy)
        .overlay { if purchases.busy { ProgressView().controlSize(.large).tint(Color.ink) } }
        .manageSubscriptionsSheet(isPresented: $managesPlan)
        .confirmationDialog(photoCount == 1 ? "Delete your photo from this app?" : "Delete all \(photoCount) photos from this app?",
                            isPresented: $asksToDelete, titleVisibility: .visible) {
            Button("Delete", role: .destructive) { model.removeAllPhotos() }
        } message: {
            Text("The ones in your photo library stay.")
        }
        .alert(purchases.message ?? "", isPresented: Binding(get: { purchases.message != nil && !model.showsPlus }, set: { if !$0 { purchases.message = nil } })) {
            Button("OK") {}
        }
    }

    private var divider: some View { Color.line.frame(height: 1) }

    private func group(@ViewBuilder _ rows: () -> some View) -> some View {
        VStack(spacing: 0) { rows() }.font(.sora(17, .semibold)).buttonStyle(.plain)
            .padding(.horizontal, 18).background(Color.card, in: .rect(cornerRadius: 24))
    }

    private func row(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                Text(title)
                Spacer()
                Image(systemName: "chevron.right").font(.system(size: 14, weight: .semibold)).foregroundStyle(Color.soft)
            }
            .frame(minHeight: 54).contentShape(.rect)
        }
    }
}

struct PrivacyView: View {
    var body: some View {
        Page {
            VStack(alignment: .leading, spacing: 18) {
                Heading(text: "Privacy")
                part("Your photos stay on your phone", "The app only sees the photos you pick. Cutting out your car happens on your iPhone, and nothing is uploaded.")
                part("We collect nothing", "There is no account, no ads and no tracking. We do not know who you are or how you use the app.")
                part("Apple handles payments", "If you buy Plus, Apple takes the payment. We never see your card or your name.")
                part("Deleting", "Use Delete my photo in Settings, or delete the app, and everything is gone.")
                if let page = Links.privacyPage {
                    Link("Read the full policy", destination: page).font(.sora(16, .semibold)).foregroundStyle(Glow.pink.color)
                }
            }
        } footer: { EmptyView() }
    }
    private func part(_ title: String, _ text: String) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title).font(.sora(18, .semibold))
            Text(text).font(.sora(16)).lineSpacing(4).foregroundStyle(Color.soft)
        }
    }
}
