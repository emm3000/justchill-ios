import CoreDomain
import CoreTesting
import Testing

@testable import FeatureLoan

/// The table of states of Deudas in `docs/product/debts.md`.
@Suite(.timeLimit(.minutes(1)))
struct DebtsStatesTests {
    private let fixture: LoanFixture

    init() throws {
        fixture = try LoanFixture()
    }

    @Test("before anything is read Deudas is loading")
    func startsLoading() {
        #expect(fixture.makeDebtsModel(loans: fixture.makeRepository()).phase == .loading)
    }

    @Test("what is stored is shown once it is read")
    func showsDebts() async throws {
        let model = fixture.makeDebtsModel(loans: fixture.makeRepository(try AnaLoans.both()))
        let reading = model.readLikeTheScreen()
        defer { reading.cancel() }

        await model.wait { $0.phase != .loading }

        #expect(model.phase == .loaded(LoanLedger(try AnaLoans.both()), isOutdated: false))
    }

    @Test("a Payment deleted while Deudas is on screen changes what is left")
    func followsWrite() async throws {
        let loans = fixture.makeRepository(try AnaLoans.both())
        let model = fixture.makeDebtsModel(loans: loans)
        let reading = model.readLikeTheScreen()
        defer { reading.cancel() }
        await model.wait { $0.ledger != nil }
        #expect(model.ledger?.total(.lent) == (try Amount(cents: 24_500)))

        _ = try await loans.delete(PaymentID("concert-paid-1"))
        await model.wait { $0.ledger?.loans.first?.payments.isEmpty == true }

        #expect(model.ledger?.total(.lent) == (try Amount(cents: 30_000)))
    }

    @Test("a first read that fails shows no debts")
    func failsWithNothingOnScreen() async {
        let model = fixture.makeDebtsModel(loans: FailingLoanRepository(failure: .storageFailure))

        await model.observe()

        #expect(model.phase == .failed)
    }

    @Test("a later read that fails keeps the people on screen, as outdated")
    func keepsPeopleOnLaterFailure() async throws {
        let model = try await makeModelThatFailedLater(try AnaLoans.both())

        #expect(model.phase == .loaded(LoanLedger(try AnaLoans.both()), isOutdated: true))
    }

    @Test("a later read that fails with no debts on screen says that they could not be read")
    func failsAfterNoDebts() async throws {
        let model = try await makeModelThatFailedLater([])

        #expect(model.phase == .failed)
    }

    @Test("each failed read is told, also one like the one before")
    func tellsEachFailedRead() async {
        let model = fixture.makeDebtsModel(loans: FailingLoanRepository(failure: .storageFailure))

        await model.observe()
        #expect(model.failedReads == 1)
        model.readAgain()
        await model.observe()

        #expect(model.failedReads == 2)
    }

    @Test("a later read that fails is told once, whatever was on screen", arguments: [true, false])
    func tellsLaterFailedRead(hasDebts: Bool) async throws {
        let model = try await makeModelThatFailedLater(hasDebts ? AnaLoans.both() : [])

        #expect(model.failedReads == 1)
    }

    @Test("reading again with nothing on screen goes back to loading")
    func loadsAgain() async {
        let model = fixture.makeDebtsModel(loans: FailingLoanRepository(failure: .storageFailure))
        await model.observe()

        model.readAgain()

        #expect(model.phase == .loading)
    }

    @Test("reading again after a failure shows the debts")
    func showsDebtsAfterFailure() async throws {
        let loans = fixture.makeRepository(try AnaLoans.both(), ledgerFailure: .storageFailure)
        let model = fixture.makeDebtsModel(loans: loans)
        let reading = model.readLikeTheScreen()
        defer { reading.cancel() }
        await model.wait { $0.phase == .failed }

        loans.stopFailing()
        model.readAgain()
        await model.wait { $0.ledger != nil }

        #expect(!model.isOutdated)
    }

    @Test("reading again with people on screen keeps them, outdated, until the answer comes")
    func keepsOutdatedPeople() async throws {
        let model = try await makeModelThatFailedLater(try AnaLoans.both())

        model.readAgain()
        #expect(model.isOutdated)

        let reading = model.readLikeTheScreen()
        defer { reading.cancel() }
        await model.wait { !$0.isOutdated }
        #expect(model.ledger != nil)
    }

    @Test("coming back after a failure reads again")
    func readsAgainOnReturn() async throws {
        let model = try await makeModelThatFailedLater(try AnaLoans.both())
        let failedAttempt = model.readAttempt

        model.comeBack()

        #expect(model.readAttempt != failedAttempt)
    }

    @Test("coming back to debts that were read does not read them again")
    func keepsReadingOnReturn() async throws {
        let model = fixture.makeDebtsModel(loans: fixture.makeRepository(try AnaLoans.both()))
        let reading = model.readLikeTheScreen()
        defer { reading.cancel() }
        await model.wait { $0.ledger != nil }
        let attempt = model.readAttempt

        model.comeBack()

        #expect(model.readAttempt == attempt)
    }

    @Test("past midnight a debt of today is one of yesterday, with no new read", arguments: DayChange.allCases)
    func movesToday(change: DayChange) async throws {
        // 28 Dec 2026, 23:59 in Lima.
        let clock = try MovableClock("2026-12-29T04:59:00Z")
        let lunch = try LoanWithPayments.fixture("lunch", cents: 12_000, on: "2026-12-28")
        let model = fixture.makeDebtsModel(loans: fixture.makeRepository([lunch]), clock: clock)
        let reading = model.readLikeTheScreen()
        defer { reading.cancel() }
        await model.wait { $0.ledger != nil }
        let ana = try #require(model.ledger?.people(owing: .lent).first)
        #expect(ana.dateLine(today: model.today) == "Desde hoy")

        try clock.move(to: "2026-12-29T05:00:00Z")
        switch change {
        case .midnight: model.dayChanged()
        case .comingBack: model.comeBack()
        }

        #expect(ana.dateLine(today: model.today) == "Desde ayer")
    }

    /// Read once, and failed after. Nobody is reading when it returns.
    private func makeModelThatFailedLater(_ stored: [LoanWithPayments]) async throws -> DebtsModel {
        let loans = fixture.makeRepository(stored)
        let model = fixture.makeDebtsModel(loans: loans)
        let reading = Task { await model.observe() }
        await model.wait { $0.ledger != nil }
        loans.failLedgerReads(with: .storageFailure)
        await reading.value
        return model
    }
}
