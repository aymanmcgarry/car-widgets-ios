import Observation
import StoreKit

/// Plus: one payment, kept for good. Apple handles the money, the app only asks if it was paid.
@MainActor @Observable
final class Purchases {
    static let plusID = "com.dashpane.app.plus.forever"

    private(set) var plus: Product?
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
        guard plus == nil else { return }
        couldNotLoad = false
        plus = try? await Product.products(for: [Self.plusID]).first
        couldNotLoad = plus == nil
    }

    func buy() async {
        guard let plus else { return }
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

    /// Plus only turns off when Apple's own record says it was refunded, never because the phone is offline.
    func refresh() async {
        guard case .verified(let transaction)? = await Transaction.latest(for: Self.plusID) else { return }
        model.update { $0.hasPlus = transaction.revocationDate == nil }
    }
}
