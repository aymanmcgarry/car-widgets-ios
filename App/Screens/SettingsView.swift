import StoreKit
import SwiftUI

struct SettingsView: View {
    @Environment(AppModel.self) private var model
    @Environment(Purchases.self) private var purchases
    @Environment(\.openURL) private var openURL
    @State private var asksToDelete = false
    @State private var managesPlan = false

    private var photoCount: Int { model.setup.photos.count }

    var body: some View {
        @Bindable var purchases = purchases
        Page {
            VStack(alignment: .leading, spacing: 16) {
                Heading(text: "Settings").padding(.bottom, 6)
                group {
                    HStack {
                        Text("Your version")
                        Spacer()
                        Text(model.setup.hasPlus ? "Plus" : "Free").foregroundStyle(Color.soft)
                    }
                    .frame(minHeight: 54).accessibilityElement(children: .combine)
                    if let line = purchases.news?.line {
                        Text(line).font(.sora(15)).foregroundStyle(Color.soft).frame(maxWidth: .infinity, alignment: .leading).padding(.bottom, 14)
                    }
                    divider
                    if model.setup.hasPlus { row("Manage plan") { managesPlan = true } } else { row("Get Plus") { model.openPlus() } }
                    divider
                    row("New every month") { model.path.append(.news) }
                    divider
                    row("Restore purchase") { Task { await purchases.restore() } }
                }
                group {
                    row("Help with car setup") { model.path.append(.carGuide) }
                    divider
                    row("Contact us") { openURL(Links.support) }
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
        .manageSubscriptionsSheet(isPresented: $managesPlan)
        .onChange(of: managesPlan) { _, isOpen in if !isOpen { Task { await purchases.refresh() } } }
        .disabled(purchases.busy)
        .overlay { if purchases.busy { ProgressView().controlSize(.large).tint(Color.ink) } }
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

    private func row(_ title: LocalizedStringResource, action: @escaping () -> Void) -> some View {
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
                Link("Read the full policy", destination: Links.privacy).font(.sora(16, .semibold)).foregroundStyle(Glow.pink.color)
                    .frame(minHeight: 44)
            }
        } footer: { EmptyView() }
    }
    private func part(_ title: LocalizedStringResource, _ text: LocalizedStringResource) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title).font(.sora(18, .semibold))
            Text(text).font(.sora(16)).lineSpacing(4).foregroundStyle(Color.soft)
        }
    }
}

extension PlanNews {
    /// How the plan stands, in one line.
    var line: String? {
        let day = Date.FormatStyle.dateTime.month(.wide).day()
        if isRefunded { return nil }
        if cardFailed { return String(localized: "Apple could not charge your card. Update it in your Apple Account to keep Plus.") }
        if let end { return end > .now ? String(localized: "Plus stays on until \(end.formatted(day))") : nil }
        return paidUntil > .now ? String(localized: "Renews \(paidUntil.formatted(day))") : nil
    }
}
