import Observation
import StoreKit

/// Plus, paid by the month or by the year. Apple handles the money, the app only asks how the plan stands.
@MainActor @Observable
final class Purchases {
    nonisolated static let monthlyID = "com.carglance.app.plus.monthly"
    nonisolated static let yearlyID = "com.carglance.app.plus.yearly"

    /// The month first, then the year.
    private(set) var plans: [Product] = []
    /// The plan the button buys.
    var chosenID = Purchases.yearlyID
    var chosen: Product? { plans.first { $0.id == chosenID } ?? plans.first }

    private(set) var news: PlanNews?
    private(set) var couldNotLoad = false
    private(set) var busy = false
    var message: String?

    @ObservationIgnored private var asking: Task<Void, Never>?
    private let model: AppModel
    private let find: () async throws -> [Product]
    private let sync: () async throws -> Void

    /// Tests can stand in for the App Store, to see what happens when it cannot be reached.
    init(model: AppModel, find: @escaping () async throws -> [Product] = { try await Product.products(for: [Purchases.monthlyID, Purchases.yearlyID]) },
         sync: @escaping () async throws -> Void = { try await AppStore.sync() }) {
        self.model = model
        self.find = find
        self.sync = sync
    }

    /// Runs for as long as the app is open.
    func watch() async {
        await refresh()
        await load()
        // A purchase that is approved or finished later is sometimes only heard of as a change of the plan, so both are followed.
        await withTaskGroup(of: Void.self) { group in
            group.addTask {
                for await update in Transaction.updates {
                    if case .verified(let transaction) = update { await transaction.finish() }
                    await self.refresh()
                }
            }
            group.addTask {
                for await _ in Product.SubscriptionInfo.Status.updates { await self.refresh() }
            }
        }
    }

    func load() async {
        guard plans.isEmpty else { return }
        couldNotLoad = false
        plans = ((try? await find()) ?? []).sorted { $0.price < $1.price }
        couldNotLoad = plans.isEmpty
    }

    func buy() async {
        // Two quick taps must not pay twice.
        guard let chosen, !busy else { return }
        busy = true
        defer { busy = false }
        trace("buy starts")
        defer { trace("buy is over, message \(message ?? "none")") }
        do {
            var result = try await chosen.purchase()
            trace("Apple answered the purchase")
            // After a plan has ended, iOS 27 can hand back the old month instead of selling a new one. Then it is asked once more.
            if case .success(.verified(let old)) = result, let end = old.expirationDate, end <= .now {
                await old.finish()
                result = try await chosen.purchase()
            }
            switch result {
            case .success(.verified(let transaction)):
                await transaction.finish()
                await refresh()
            case .success(.unverified):
                message = String(localized: "Apple could not confirm this purchase. You can try Restore in a minute.")
            case .pending:
                message = String(localized: "This purchase is waiting for approval. Plus turns on by itself once it is approved.")
            case .userCancelled:
                break
            @unknown default:
                break
            }
        } catch {
            message = String(localized: "The purchase did not go through. Please try again.")
        }
    }

    func restore() async {
        guard !busy else { return }
        busy = true
        defer { busy = false }
        do {
            try await sync()
            await refresh()
            message = model.setup.hasPlus ? String(localized: "Plus is on.") : String(localized: "No active plan was found for this Apple Account.")
        } catch StoreKitError.userCancelled {
        } catch {
            message = String(localized: "Could not reach the App Store. Please try again.")
        }
    }

    /// Asks how the plan stands. Without an answer nothing changes, so Plus never turns off because the phone is offline.
    /// One question after the other, so an older answer never replaces a newer one.
    func refresh() async {
        let before = asking
        let now = Task {
            await before?.value
            await ask()
        }
        asking = now
        await now.value
    }

    private func ask() async {
        trace("ask starts")
        defer { trace("ask is over") }
        model.stopPlusIfOver()
        guard let transaction = await latest() else { return }
        trace("ask has the latest purchase")
        let news = await Self.news(from: transaction)
        self.news = news
        model.update { news.apply(to: &$0) }
    }

    /// Someone may have had both plans. The one that counts is paid the longest, and a refunded one only counts if there is no other.
    private func latest() async -> Transaction? {
        var found: [Transaction] = []
        for id in [Self.monthlyID, Self.yearlyID] {
            if case .verified(let transaction)? = await Transaction.latest(for: id) { found.append(transaction) }
        }
        var kept: [Transaction] = []
        for transaction in found where transaction.revocationDate == nil && !transaction.isUpgraded {
            if await transaction.subscriptionStatus.map({ Self.isReal($0.state) }) ?? true { kept.append(transaction) }
        }
        return (kept.isEmpty ? found : kept).max { ($0.expirationDate ?? .distantPast) < ($1.expirationDate ?? .distantPast) }
    }

    /// On iOS 27 a purchase that a parent refused still looks paid. Only its state gives it away: 0, which is none of Apple's five.
    static func isReal(_ state: Product.SubscriptionInfo.RenewalState) -> Bool { state.rawValue != 0 }

    /// Apple sends nothing at the moment a plan runs out. An app that stays open looks again by itself.
    func waitForTheEnd() async {
        guard let end = model.setup.plusEnds else { return }
        try? await Task.sleep(for: .seconds(max(0, end.timeIntervalSinceNow) + 1))
        // In a task of its own, because the end date changes on the way and that stops this one.
        if !Task.isCancelled { await Task { await self.refresh() }.value }
    }

    private static func news(from transaction: Transaction) async -> PlanNews {
        let paidUntil = transaction.expirationDate ?? .now
        var news = PlanNews(paidUntil: paidUntil, isRefunded: transaction.revocationDate != nil)
        guard let status = await transaction.subscriptionStatus else { return news }
        guard isReal(status.state) else {
            news.isRefunded = true
            return news
        }
        news.isUnpaid = status.state == .inBillingRetryPeriod
        news.cardFailed = news.isUnpaid
        guard let renewal = try? status.renewalInfo.payloadValue else { return news }
        news.cardFailed = news.isUnpaid || renewal.isInBillingRetry || renewal.expirationReason == .billingError
        news.extraDaysUntil = status.state == .inGracePeriod ? renewal.gracePeriodExpirationDate : nil
        news.renews = renewal.willAutoRenew && renewal.expirationReason == nil
        if status.state == .expired, news.renews {
            // A renewal the phone has not heard about yet. Give it three days to get online.
            news.renews = false
            news.extraDaysUntil = paidUntil.addingTimeInterval(3 * 86400)
        }
        return news
    }
}
