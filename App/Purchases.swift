import Observation
import StoreKit

/// Plus: one yearly plan and one single payment. Apple handles the money, the app only asks if it was paid.
@MainActor @Observable
final class Purchases {
    static let yearlyID = "com.dashpane.app.plus.yearly"
    static let foreverID = "com.dashpane.app.plus.forever"

    enum Plan { case yearly, forever }

    private(set) var yearly: Product?
    private(set) var forever: Product?
    private(set) var plan: Plan?
    private(set) var couldNotLoad = false
    private(set) var busy = false
    var message: String?

    private let model: AppModel

    init(model: AppModel) { self.model = model }

    /// Runs for as long as the app is open.
    func watch() async {
        await refresh()
        await load()
        for await update in Transaction.updates {
            if case .verified(let transaction) = update { await transaction.finish() }
            await refresh()
        }
    }

    func load() async {
        guard yearly == nil || forever == nil else { return }
        couldNotLoad = false
        let products = (try? await Product.products(for: [Self.yearlyID, Self.foreverID])) ?? []
        yearly = products.first { $0.id == Self.yearlyID }
        forever = products.first { $0.id == Self.foreverID }
        couldNotLoad = yearly == nil || forever == nil
    }

    /// Returns true once Plus is on.
    func buy(_ product: Product) async -> Bool {
        busy = true
        defer { busy = false }
        do {
            switch try await product.purchase() {
            case .success(.verified(let transaction)):
                await transaction.finish()
                await refresh()
                return model.setup.hasPlus
            case .success(.unverified):
                message = "Apple could not confirm this purchase. You can try Restore in a minute."
            case .pending:
                message = "This purchase is waiting for approval. Plus turns on by itself once it is approved."
            case .userCancelled:
                break
            @unknown default:
                break
            }
        } catch {
            message = "The purchase did not go through. Please try again."
        }
        return false
    }

    func restore() async {
        busy = true
        defer { busy = false }
        do {
            try await AppStore.sync()
            await refresh()
            message = model.setup.hasPlus ? "Plus is on." : "No earlier purchase was found for this Apple Account."
        } catch StoreKitError.userCancelled {
        } catch {
            message = "Could not reach the App Store. Please try again."
        }
    }

    func refresh() async {
        var found: Plan?
        for await entitlement in Transaction.currentEntitlements {
            guard case .verified(let transaction) = entitlement else { continue }
            if transaction.productID == Self.foreverID { found = .forever }
            if transaction.productID == Self.yearlyID, found == nil { found = .yearly }
        }
        plan = found
        if found != nil {
            model.update { $0.hasPlus = true }
        } else if model.setup.hasPlus, await hasEnded() {
            model.update { $0.hasPlus = false }
        }
    }

    /// Plus only turns off when Apple's own record says it ended, never because the phone is offline.
    private func hasEnded() async -> Bool {
        for id in [Self.yearlyID, Self.foreverID] {
            guard case .verified(let transaction)? = await Transaction.latest(for: id) else { continue }
            if transaction.revocationDate != nil { return true }
            if let end = transaction.expirationDate, end < .now { return true }
        }
        return false
    }
}
