import Observation
import StoreKit

/// Plus: one payment, kept for good. Apple handles the money, the app only asks if it was paid.
@MainActor @Observable
final class Purchases {
    nonisolated static let plusID = "com.dashpane.app.plus.forever"

    private(set) var plus: Product?
    private(set) var couldNotLoad = false
    private(set) var busy = false
    var message: String?

    private let model: AppModel
    private let find: () async throws -> Product?
    private let sync: () async throws -> Void

    /// Tests can stand in for the App Store, to see what happens when it cannot be reached.
    init(model: AppModel, find: @escaping () async throws -> Product? = { try await Product.products(for: [Purchases.plusID]).first },
         sync: @escaping () async throws -> Void = { try await AppStore.sync() }) {
        self.model = model
        self.find = find
        self.sync = sync
    }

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
        guard plus == nil else { return }
        couldNotLoad = false
        plus = try? await find()
        couldNotLoad = plus == nil
    }

    func buy() async {
        // Two quick taps must not pay twice.
        guard let plus, !busy else { return }
        busy = true
        defer { busy = false }
        do {
            switch try await plus.purchase() {
            case .success(.verified(let transaction)):
                await transaction.finish()
                await refresh()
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
    }

    func restore() async {
        guard !busy else { return }
        busy = true
        defer { busy = false }
        do {
            try await sync()
            await refresh()
            message = model.setup.hasPlus ? "Plus is on." : "No earlier purchase was found for this Apple Account."
        } catch StoreKitError.userCancelled {
        } catch {
            message = "Could not reach the App Store. Please try again."
        }
    }

    /// Plus only turns off when Apple's own record says it was refunded, never because the phone is offline.
    func refresh() async {
        guard case .verified(let transaction)? = await Transaction.latest(for: Self.plusID) else { return }
        model.update { $0.hasPlus = transaction.revocationDate == nil }
    }
}
