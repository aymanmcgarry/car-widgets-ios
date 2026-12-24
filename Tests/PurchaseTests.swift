import StoreKitTest
import XCTest
@testable import Dashpane

@MainActor
final class PurchaseTests: XCTestCase {
    private var session: SKTestSession!
    private var model: AppModel!
    private var purchases: Purchases!

    override func setUp() async throws {
        session = try SKTestSession(configurationFileNamed: "Plus")
        session.resetToDefaultState()
        session.disableDialogs = true
        session.clearTransactions()
        Store.save(Setup())
        model = AppModel()
        purchases = Purchases(model: model)
    }

    override func tearDown() async throws { session.clearTransactions() }

    /// Apple's test store takes a moment to pass on that a purchase ended.
    private func waitUntilPlusIsOff() async {
        for _ in 0..<20 {
            await purchases.refresh()
            if !model.setup.hasPlus { return }
            try? await Task.sleep(for: .milliseconds(500))
        }
    }

    func testPrices() async {
        await purchases.load()
        XCTAssertEqual(purchases.yearly?.displayPrice, "$9.99")
        XCTAssertEqual(purchases.forever?.displayPrice, "$19.99")
    }

    func testYearlyTurnsOnAndEnds() async throws {
        await purchases.load()
        let bought = await purchases.buy(try XCTUnwrap(purchases.yearly))
        XCTAssertTrue(bought)
        XCTAssertEqual(purchases.plan, .yearly)
        XCTAssertTrue(Store.load().hasPlus)

        try session.expireSubscription(productIdentifier: Purchases.yearlyID)
        await waitUntilPlusIsOff()
        XCTAssertFalse(Store.load().hasPlus)
    }

    func testOnePaymentTurnsOnAndARefundTurnsOff() async throws {
        await purchases.load()
        let bought = await purchases.buy(try XCTUnwrap(purchases.forever))
        XCTAssertTrue(bought)
        XCTAssertEqual(purchases.plan, .forever)

        let transaction = try XCTUnwrap(session.allTransactions().first)
        try session.refundTransaction(identifier: transaction.identifier)
        await waitUntilPlusIsOff()
        XCTAssertFalse(Store.load().hasPlus)
    }

    func testPlusStaysOnWhenAppleSaysNothing() async {
        model.update { $0.hasPlus = true }
        await purchases.refresh()
        XCTAssertTrue(model.setup.hasPlus)
    }
}
