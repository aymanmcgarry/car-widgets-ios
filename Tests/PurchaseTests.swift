import StoreKit
import StoreKitTest
import XCTest
@testable import Carglance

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
        // The rules are the same for both plans. The yearly one has its own tests.
        purchases.chosenID = Purchases.monthlyID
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

    func testPrices() {
        XCTAssertEqual(purchases.plans.map(\.displayPrice), ["$4.99", "$19.99"])
        XCTAssertEqual(purchases.plans.map { $0.subscription?.subscriptionPeriod.unit }, [.month, .year])
        XCTAssertEqual(purchases.plans.map { $0.subscription?.subscriptionPeriod.value }, [1, 1])
        XCTAssertTrue(purchases.plans.allSatisfy { $0.type == .autoRenewable && $0.subscription?.introductoryOffer == nil }, "No trial that turns into a charge")
    }

    func testTheYearlyPlanTurnsPlusOnForAYear() async throws {
        purchases.chosenID = Purchases.yearlyID
        await purchases.buy()
        XCTAssertTrue(Store.load().hasPlus)
        XCTAssertGreaterThan(try XCTUnwrap(purchases.news?.paidUntil), .now.addingTimeInterval(360 * 86400))
        try session.refundTransaction(identifier: XCTUnwrap(session.allTransactions().first).identifier)
        let isOff = try await refreshed(false, "yearly refund")
        XCTAssertTrue(isOff)
    }

    func testSwitchingFromTheMonthToTheYearKeepsPlusOn() async throws {
        await purchases.buy()
        purchases.chosenID = Purchases.yearlyID
        await purchases.buy()
        await purchases.refresh()
        XCTAssertTrue(model.setup.hasPlus)
        XCTAssertGreaterThan(try XCTUnwrap(purchases.news?.paidUntil), .now.addingTimeInterval(360 * 86400))
    }

    /// Keeps asking until Plus is on or off. Prints what Apple's test store said, to learn from.
    private func refreshed(_ isOn: Bool, _ step: String) async throws -> Bool {
        for _ in 0..<40 where model.setup.hasPlus != isOn {
            try await Task.sleep(for: .milliseconds(500))
            await purchases.refresh()
        }
        print("PLAN \(step):", purchases.news as Any)
        return model.setup.hasPlus == isOn
    }

    func testBuyingTurnsOnAndARefundTurnsOff() async throws {
        await purchases.buy()
        XCTAssertTrue(Store.load().hasPlus)
        XCTAssertNil(purchases.message)
        XCTAssertNil(Store.load().plusEnds)
        XCTAssertGreaterThan(try XCTUnwrap(purchases.news?.paidUntil), .now)

        try session.refundTransaction(identifier: XCTUnwrap(session.allTransactions().first).identifier)
        let isOff = try await refreshed(false, "refund")
        XCTAssertTrue(isOff)
        XCTAssertFalse(Store.load().hasPlus)
    }

    func testRenewingKeepsPlusOn() async throws {
        await purchases.buy()
        let first = try XCTUnwrap(purchases.news?.paidUntil)
        try session.forceRenewalOfSubscription(productIdentifier: Purchases.monthlyID)
        for _ in 0..<20 where purchases.news.map({ $0.paidUntil <= first }) ?? true {
            try await Task.sleep(for: .milliseconds(500))
            await purchases.refresh()
        }
        XCTAssertGreaterThan(try XCTUnwrap(purchases.news?.paidUntil), first)
        XCTAssertTrue(model.setup.hasPlus)
    }

    func testCanceledPlusStaysUntilThePaidMonthEnds() async throws {
        await purchases.buy()
        try session.disableAutoRenewForTransaction(identifier: XCTUnwrap(session.allTransactions().first).identifier)
        for _ in 0..<20 where model.setup.plusEnds == nil {
            try await Task.sleep(for: .milliseconds(500))
            await purchases.refresh()
        }
        print("PLAN canceled:", purchases.news as Any)
        XCTAssertTrue(model.setup.hasPlus)
        XCTAssertEqual(model.setup.plusEnds, purchases.news?.paidUntil)
        XCTAssertTrue(purchases.news?.line?.hasPrefix("Plus stays on until") == true)

        try session.expireSubscription(productIdentifier: Purchases.monthlyID)
        let isOff = try await refreshed(false, "ended")
        XCTAssertTrue(isOff)
    }

    func testAFailedCardGetsTheExtraDaysAndThenEnds() async throws {
        session.billingGracePeriodIsEnabled = true
        session.shouldEnterBillingRetryOnRenewal = true
        await purchases.buy()
        try session.forceRenewalOfSubscription(productIdentifier: Purchases.monthlyID)
        for _ in 0..<20 where purchases.news?.cardFailed != true {
            try await Task.sleep(for: .milliseconds(500))
            await purchases.refresh()
        }
        print("PLAN extra days:", purchases.news as Any)
        XCTAssertTrue(model.setup.hasPlus)
        XCTAssertNotNil(model.setup.plusEnds)
        XCTAssertEqual(purchases.news?.line, "Apple could not charge your card. Update it in your Apple Account to keep Plus.")
    }

    func testAFailedCardWithoutExtraDaysEndsPlus() async throws {
        session.shouldEnterBillingRetryOnRenewal = true
        await purchases.buy()
        try session.forceRenewalOfSubscription(productIdentifier: Purchases.monthlyID)
        let isOff = try await refreshed(false, "card failed")
        XCTAssertTrue(isOff)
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
        // Apple's test store sometimes refuses the first purchase after a failure, so a person's second tap counts too.
        for attempt in 1...3 where !model.setup.hasPlus {
            print("PLAN attempt \(attempt)")
            // The first tries go straight through, the last one after the test store has started over.
            if attempt == 3 {
                session.resetToDefaultState()
                session.disableDialogs = true
            }
            try await Task.sleep(for: .seconds(1))
            await purchases.buy()
        }
        XCTAssertTrue(model.setup.hasPlus)
        XCTAssertFalse(purchases.busy)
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
        XCTAssertEqual(purchases.message, "No active plan was found for this Apple Account.")
    }

    /// The state of a refused purchase on iOS 27. Apple's own states are 1 to 5.
    func testAStateThatIsNoneOfApplesDoesNotCount() {
        XCTAssertFalse(Purchases.isReal(.init(rawValue: 0)))
        for state in [Product.SubscriptionInfo.RenewalState.subscribed, .expired, .inBillingRetryPeriod, .inGracePeriod, .revoked] { XCTAssertTrue(Purchases.isReal(state)) }
    }

    func testPlusStopsAtItsEndWhileTheAppIsOpen() async {
        model.update { $0.hasPlus = true; $0.plusEnds = .now.addingTimeInterval(2) }
        await purchases.waitForTheEnd()
        XCTAssertFalse(model.setup.hasPlus)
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
        XCTAssertNil(offline.chosen)
        await offline.restore()
        XCTAssertEqual(offline.message, "Could not reach the App Store. Please try again.")
    }
}
