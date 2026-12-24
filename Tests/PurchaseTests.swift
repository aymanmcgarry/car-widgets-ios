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

    func testPrice() async {
        await purchases.load()
        XCTAssertEqual(purchases.plus?.displayPrice, "$19.99")
    }

    func testBuyingTurnsOnAndARefundTurnsOff() async throws {
        await purchases.load()
        await purchases.buy()
        XCTAssertTrue(Store.load().hasPlus)

        let transaction = try XCTUnwrap(session.allTransactions().first)
        try session.refundTransaction(identifier: transaction.identifier)
        // Apple's test store takes a moment to pass on a refund.
        for _ in 0..<40 where model.setup.hasPlus {
            try await Task.sleep(for: .milliseconds(500))
            await purchases.refresh()
        }
        XCTAssertFalse(Store.load().hasPlus)
    }

    func testPlusStaysOnWhenAppleSaysNothing() async {
        model.update { $0.hasPlus = true }
        await purchases.refresh()
        XCTAssertTrue(model.setup.hasPlus)
    }
}
