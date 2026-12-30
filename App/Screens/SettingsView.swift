import StoreKit
import SwiftUI

struct SettingsView: View {
    @Environment(AppModel.self) private var model
    @Environment(Purchases.self) private var purchases
    @Environment(\.openURL) private var openURL
    @State private var asksToDelete = false
    /// When Apple's page for the plan was asked for and has not come and gone yet.
    @State private var askedForPlan: Date?

    private var photos: [String] { model.setup.photos }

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
                    if model.setup.hasPlus { row("Manage plan") { managePlan() } } else { row("Get Plus") { model.openPlus() } }
                    divider
                    row("New every month") { model.path.append(.news) }
                    divider
                    row("Restore purchase") { Task { await purchases.restore() } }
                }
                group {
                    row("Help with car setup") { model.path.append(.carGuide) }
                    divider
                    row("Send feedback") { openURL(Links.support) }
                }
                group {
                    row("Privacy") { model.path.append(.privacy) }
                    divider
                    row("Terms") { openURL(Links.terms) }
                }
                if model.hasMadeSomething {
                    group {
                        // Free for everyone, also for photos that only show with Plus.
                        if !photos.isEmpty {
                            ShareLink(items: photos.map { Store.picture(of: $0, large: true) }) { label(photos.count == 1 ? "Save my picture" : "Save my pictures") }
                            Text("Choose Save Image. The first time, iPhone asks if Carglance may add pictures to Photos.")
                                .font(.sora(15)).foregroundStyle(Color.soft).frame(maxWidth: .infinity, alignment: .leading).padding(.bottom, 14)
                            divider
                        }
                        if !model.setup.writtenOut.isEmpty {
                            ShareLink(item: model.setup.writtenOut) { label("Save what I typed") }
                            divider
                        }
                        Button { asksToDelete = true } label: {
                            Text("Delete everything I made").foregroundStyle(Glow.pink.color)
                                .frame(maxWidth: .infinity, minHeight: 54, alignment: .leading).contentShape(.rect)
                        }
                    }
                }
                Text("No account, no ads, no tracking. Everything is saved on this phone.")
                    .font(.sora(15)).lineSpacing(3).foregroundStyle(Color.soft).padding(.horizontal, 6)
                Link("Sample car photo by Bill Abbott, CC BY 4.0, edited", destination: Links.credits)
                    .font(.sora(15)).foregroundStyle(Color.soft).multilineTextAlignment(.leading)
                    .frame(minHeight: 44, alignment: .leading).padding(.horizontal, 6)
            }
        } footer: { EmptyView() }
        .disabled(purchases.busy)
        .overlay { if purchases.busy { ProgressView().controlSize(.large).tint(Color.ink) } }
        .alert("Delete everything you made?", isPresented: $asksToDelete) {
            Button("Delete", role: .destructive) { model.deleteEverything() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This cannot be undone. Photos in your photo library stay.")
        }
        .alert(purchases.message ?? "", isPresented: Binding(get: { purchases.message != nil && !model.showsPlus }, set: { if !$0 { purchases.message = nil } })) {
            Button("OK") {}
        }
    }

    /// Apple's own page to change or cancel the plan. On iOS 27 it sometimes does not come and gives no error,
    /// so a second press, or an error, opens the same page in the App Store instead.
    private func managePlan() {
        if let asked = askedForPlan, Date.now.timeIntervalSince(asked) > 3 {
            askedForPlan = nil
            return openURL(Links.plans)
        }
        guard askedForPlan == nil else { return }
        guard let scene = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first(where: { $0.activationState == .foregroundActive })
        else { return openURL(Links.plans) }
        let asked = Date.now
        askedForPlan = asked
        Task {
            do {
                #if DEBUG
                if !ProcessInfo.processInfo.arguments.contains("-noplanpage") { try await AppStore.showManageSubscriptions(in: scene) }
                #else
                try await AppStore.showManageSubscriptions(in: scene)
                #endif
                // Back within a second: nobody closes a page that fast, so it never came. The next press takes the other way.
                if Date.now.timeIntervalSince(asked) > 1, askedForPlan == asked { askedForPlan = nil }
            } catch {
                if askedForPlan == asked { askedForPlan = nil }
                if case StoreKitError.userCancelled = error {} else { openURL(Links.plans) }
            }
            await purchases.refresh()
        }
    }

    private var divider: some View { Color.line.frame(height: 1) }

    private func group(@ViewBuilder _ rows: () -> some View) -> some View {
        VStack(spacing: 0) { rows() }.font(.sora(17, .semibold)).buttonStyle(.plain)
            .padding(.horizontal, 18).background(Color.card, in: .rect(cornerRadius: 24))
    }

    private func row(_ title: LocalizedStringResource, action: @escaping () -> Void) -> some View {
        Button(action: action) { label(title) }
    }

    private func label(_ title: LocalizedStringResource) -> some View {
        HStack {
            Text(title)
            Spacer()
            Image(systemName: "chevron.forward").font(.system(size: 14, weight: .semibold)).foregroundStyle(Color.soft)
        }
        .frame(minHeight: 54).contentShape(.rect)
    }
}

extension Setup {
    /// Everything typed as plain text, to keep outside the app. Free, also for what only shows with Plus.
    var writtenOut: String {
        let list = dates.sorted { $0.day.date() < $1.day.date() }.map { date in
            "\(date.title): \(date.day.date().formatted(date: .long, time: .omitted))" + (date.repeats == .never ? "" : " (\(date.repeats.title))")
        }
        let next = service.map { note in
            let title = note.title.isEmpty ? String(localized: "Oil change") : note.title
            let due = [note.mileage.map { "\($0.formatted()) \(note.unit)" }, note.day?.date().formatted(date: .long, time: .omitted)]
            return "\(title): \(due.compactMap(\.self).joined(separator: ", "))"
        }
        var lines: [String] = [carName] + list
        lines.append(next ?? "")
        lines += facts.rows.map { "\($0.name): \($0.value)" }
        lines.append(live.spot)
        return lines.filter { !$0.isEmpty }.joined(separator: "\n")
    }
}

struct PrivacyView: View {
    var body: some View {
        Page {
            VStack(alignment: .leading, spacing: 18) {
                Heading(text: "Privacy")
                part("Your photos stay on your phone", "The app only sees the photos you pick. Cutting out your car happens on your iPhone, and no photo is uploaded.")
                part("What you type stays on your phone", "Your dates, drives, parking spot and car card are saved only on your iPhone.")
                part("Your location is only for the weather", "The app asks for it only when you tap Show my weather. Your rough location goes to Apple Weather, which does not know who you are. We never see it.")
                part("We collect nothing", "There is no account, no ads and no tracking. We do not know who you are or how you use the app.")
                part("Apple handles payments", "If you buy Plus, Apple takes the payment. We never see your card or your name.")
                part("Deleting", "Use Delete everything I made in Settings, or delete the app, and it is all gone.")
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
