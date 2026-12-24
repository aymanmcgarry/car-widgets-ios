import StoreKitTest
import XCTest
@testable import Dashpane

@MainActor
final class PurchaseTests: XCTestCase {
    private var session: SKTestSession!
    private var model: AppModel!
    private var purchases: Purchases!
    private var watching: Task<Void, Never>?

    override func setUp() async throws {
        session = try SKTestSession(configurationFileNamed: "Plus")
        session.resetToDefaultState()
        session.disableDialogs = true
        session.clearTransactions()
        Store.save(Setup())
        model = AppModel()
        purchases = Purchases(model: model)
        await purchases.load()
    }

    override func tearDown() async throws {
        watching?.cancel()
        session.resetToDefaultState()
        session.clearTransactions()
        Store.save(Setup())
    }

    /// Apple's test store takes a moment to pass on news.
    private func plusBecomes(_ isOn: Bool) async throws -> Bool {
        for _ in 0..<40 where model.setup.hasPlus != isOn { try await Task.sleep(for: .milliseconds(500)) }
        return model.setup.hasPlus == isOn
    }
    /// Listens for Apple's news, as the open app does.
    private func watch() { watching = Task { [purchases] in await purchases?.watch() } }

    func testPrice() {
        XCTAssertEqual(purchases.plus?.displayPrice, "$19.99")
        XCTAssertEqual(purchases.plus?.type, .nonConsumable)
    }

    func testBuyingTurnsOnAndARefundTurnsOff() async throws {
        watch()
        await purchases.buy()
        XCTAssertTrue(Store.load().hasPlus)
        XCTAssertNil(purchases.message)

        let transaction = try XCTUnwrap(session.allTransactions().first)
        try session.refundTransaction(identifier: transaction.identifier)
        for _ in 0..<40 where model.setup.hasPlus {
            try await Task.sleep(for: .milliseconds(500))
            await purchases.refresh()
        }
        XCTAssertFalse(Store.load().hasPlus)
    }

    func testTwoQuickTapsPayOnce() async {
        async let first: Void = purchases.buy()
        async let second: Void = purchases.buy()
        _ = await (first, second)
        XCTAssertTrue(model.setup.hasPlus)
        XCTAssertEqual(session.allTransactions().count, 1)
    }

    func testCancelingChangesNothing() async throws {
        try await session.setSimulatedError(.generic(.userCancelled), forAPI: .purchase)
        await purchases.buy()
        XCTAssertFalse(model.setup.hasPlus)
        XCTAssertNil(purchases.message)
        XCTAssertFalse(purchases.busy)
    }

    func testAFailedPaymentCanBeTriedAgain() async throws {
        try await session.setSimulatedError(.generic(.networkError(URLError(.notConnectedToInternet))), forAPI: .purchase)
        await purchases.buy()
        XCTAssertFalse(model.setup.hasPlus)
        XCTAssertEqual(purchases.message, "The purchase did not go through. Please try again.")
        try await session.setSimulatedError(nil, forAPI: .purchase)
        await purchases.buy()
        XCTAssertTrue(model.setup.hasPlus)
    }

    func testAskToBuyWaitsThenTurnsOn() async throws {
        watch()
        session.askToBuyEnabled = true
        await purchases.buy()
        XCTAssertFalse(model.setup.hasPlus)
        XCTAssertEqual(purchases.message, "This purchase is waiting for approval. Plus turns on by itself once it is approved.")
        try session.approveAskToBuyTransaction(identifier: XCTUnwrap(session.allTransactions().first).identifier)
        let isOn = try await plusBecomes(true)
        XCTAssertTrue(isOn)
    }

    func testAskToBuyRefusedStaysFree() async throws {
        watch()
        session.askToBuyEnabled = true
        await purchases.buy()
        try session.declineAskToBuyTransaction(identifier: XCTUnwrap(session.allTransactions().first).identifier)
        try await Task.sleep(for: .seconds(3))
        XCTAssertFalse(model.setup.hasPlus)
    }

    /// Apple sometimes stops a purchase, for example to show new terms, and finishes it later.
    func testAnInterruptedPurchaseFinishesLaterAndPaysOnce() async throws {
        watch()
        session.interruptedPurchasesEnabled = true
        await purchases.buy()
        print("INTERRUPTED message:", purchases.message ?? "none", "transactions:", session.allTransactions().map(\.state.rawValue))
        XCTAssertFalse(model.setup.hasPlus)
        XCTAssertFalse(purchases.busy)
        session.interruptedPurchasesEnabled = false
        try session.resolveIssueForTransaction(identifier: XCTUnwrap(session.allTransactions().first).identifier)
        let isOn = try await plusBecomes(true)
        XCTAssertTrue(isOn)
        XCTAssertEqual(session.allTransactions().filter { $0.state == .purchased }.count, 1)
    }

    func testRestoreBringsPlusBackAfterReinstalling() async {
        await purchases.buy()
        Store.save(Setup())
        let fresh = AppModel()
        let again = Purchases(model: fresh, sync: {})
        XCTAssertFalse(fresh.setup.hasPlus)
        await again.restore()
        XCTAssertTrue(fresh.setup.hasPlus)
        XCTAssertEqual(again.message, "Plus is on.")
    }

    func testRestoreWithNothingToRestoreSaysSo() async {
        let purchases = Purchases(model: model, sync: {})
        await purchases.restore()
        XCTAssertFalse(model.setup.hasPlus)
        XCTAssertEqual(purchases.message, "No earlier purchase was found for this Apple Account.")
    }

    func testPlusStaysOnWhenAppleSaysNothing() async {
        model.update { $0.hasPlus = true }
        await purchases.refresh()
        XCTAssertTrue(model.setup.hasPlus)
    }

    func testNoStoreOffersToTryAgain() async {
        let offline = Purchases(model: model, find: { throw URLError(.notConnectedToInternet) }, sync: { throw URLError(.notConnectedToInternet) })
        await offline.load()
        XCTAssertTrue(offline.couldNotLoad)
        XCTAssertNil(offline.plus)
        await offline.restore()
        XCTAssertEqual(offline.message, "Could not reach the App Store. Please try again.")
    }
}
