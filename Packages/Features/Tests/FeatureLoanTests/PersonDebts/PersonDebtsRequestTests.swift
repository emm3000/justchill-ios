import CoreDomain
import CoreTesting
import Testing

@testable import FeatureLoan

/// When the page of a Person offers "Pedirle la plata". `docs/product/debts.md`.
@Suite(.timeLimit(.minutes(1)))
struct PersonDebtsRequestTests {
    private let fixture: LoanFixture

    init() throws {
        fixture = try LoanFixture()
    }

    @Test("it asks for what is left, and follows the debts until nothing is")
    func followsDebts() async throws {
        let loans = fixture.makeRepository(try AnaLoans.both())
        let model = fixture.makePersonDebtsModel(loans: loans)
        #expect(model.paymentRequest == nil)
        let observing = Task { await model.observe() }
        defer { observing.cancel() }

        await model.wait { $0.paymentRequest?.amount.cents == 24_500 }
        _ = try await loans.delete(LoanID("concert"))
        await model.wait { $0.paymentRequest?.amount.cents == 12_000 }
        _ = try await loans.delete(LoanID("lunch"))

        await model.wait { $0.paymentRequest == nil }
    }

    @Test("once the debts cannot be read again there is nothing to send, because the amount may be old")
    func endsWhenOutdated() async throws {
        let loans = fixture.makeRepository(try AnaLoans.both())
        let model = fixture.makePersonDebtsModel(loans: loans)
        let observing = Task { await model.observe() }
        await model.wait { $0.paymentRequest != nil }

        loans.failLedgerReads(with: .storageFailure)
        await observing.value

        #expect(model.paymentRequest == nil)
    }

    @Test("what the user owes is not asked for")
    func needsLent() async throws {
        let loans = fixture.makeRepository(
            try AnaLoans.both() + [.fixture("other", .borrowed, cents: 4_000, on: "2026-12-14")])
        let model = fixture.makePersonDebtsModel(.borrowed, loans: loans)
        let observing = Task { await model.observe() }
        defer { observing.cancel() }
        await model.wait { $0.phase != .loading }

        #expect(model.paymentRequest == nil)
        model.showOtherDirection()

        #expect(model.paymentRequest != nil)
    }
}
