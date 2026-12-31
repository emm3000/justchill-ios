import CoreDomain
import CoreTesting
import Testing

@testable import FeatureLoan

/// The table of states of the page of a Person in `docs/product/debts.md`.
@Suite(.timeLimit(.minutes(1)))
struct PersonDebtsStatesTests {
    private let fixture: LoanFixture

    init() throws {
        fixture = try LoanFixture()
    }

    @Test("before anything is read the page has the name")
    func startsLoading() {
        let model = fixture.makePersonDebtsModel(loans: fixture.makeRepository())

        #expect(model.phase == .loading)
        #expect(model.person.name == "Ana Torres")
    }

    @Test("only the debts with this Person are shown")
    func showsPerson() async throws {
        let rosa = try LoanWithPayments.fixture("rosa", person: "Rosa", cents: 8_000, on: "2026-12-01")
        let model = try await makeReadModel(try AnaLoans.both() + [rosa])

        #expect(model.loansByDirection?[.lent]?.loans == (try AnaLoans.both()))
        #expect(model.loansByDirection?[.borrowed] == nil)
    }

    @Test("a Payment changed while the page is open changes what is left")
    func followsPayment() async throws {
        let loans = fixture.makeRepository(try AnaLoans.both())
        let model = fixture.makePersonDebtsModel(loans: loans)
        let reading = model.readLikeTheScreen()
        defer { reading.cancel() }
        await model.wait { $0.loansByDirection != nil }
        #expect(model.loansByDirection?[.lent]?.balance.open == (try Amount(cents: 24_500)))

        let payment = try #require(try AnaLoans.concert().payments.first)
        try await loans.edit(payment, with: PaymentChanges(amount: try Amount(cents: 18_000)))
        await model.wait { $0.loansByDirection?[.lent]?.loans.first?.payments != [payment] }

        #expect(model.loansByDirection?[.lent]?.balance.open == (try Amount(cents: 12_000)))
    }

    @Test("the title follows the spelling of the latest debt")
    func followsName() async throws {
        let latest = try LoanWithPayments.fixture("latest", person: "ana torres", cents: 100, on: "2026-12-27")
        let model = try await makeReadModel(try AnaLoans.both() + [latest])

        #expect(model.person.name == "ana torres")
    }

    @Test("the last debt deleted leaves the page empty, with its name")
    func emptiesPage() async throws {
        let loans = fixture.makeRepository([try AnaLoans.lunch()])
        let model = fixture.makePersonDebtsModel(loans: loans)
        let reading = model.readLikeTheScreen()
        defer { reading.cancel() }
        await model.wait { $0.loansByDirection != nil }

        _ = try await loans.delete(LoanID("lunch"))
        await model.wait { $0.loansByDirection?.isEmpty == true }

        #expect(model.person.name == "Ana Torres")
    }

    @Test("a tap on the other direction shows it in place of this one")
    func showsOtherDirection() {
        let model = fixture.makePersonDebtsModel(.lent, loans: fixture.makeRepository())

        model.showOtherDirection()

        #expect(model.direction == .borrowed)
    }

    @Test("a first read that fails shows no debts")
    func failsWithNothingOnScreen() async {
        let model = fixture.makePersonDebtsModel(loans: FailingLoanRepository(failure: .storageFailure))

        await model.observe()

        #expect(model.phase == .failed)
    }

    @Test("a later read that fails keeps the page, as outdated")
    func keepsPageOnLaterFailure() async throws {
        let model = try await makeModelThatFailedLater(try AnaLoans.both())

        #expect(model.isOutdated)
        #expect(model.loansByDirection?[.lent]?.loans == (try AnaLoans.both()))
    }

    @Test("a later read that fails with no debt on the page says that they could not be read")
    func failsAfterNoDebts() async throws {
        let model = try await makeModelThatFailedLater([])

        #expect(model.phase == .failed)
    }

    @Test("each failed read is told, also one like the one before")
    func tellsEachFailedRead() async {
        let model = fixture.makePersonDebtsModel(loans: FailingLoanRepository(failure: .storageFailure))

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
        let model = fixture.makePersonDebtsModel(loans: FailingLoanRepository(failure: .storageFailure))
        await model.observe()

        model.readAgain()

        #expect(model.phase == .loading)
    }

    @Test("reading again keeps the page, outdated, until the answer comes")
    func keepsOutdatedPage() async throws {
        let model = try await makeModelThatFailedLater(try AnaLoans.both())

        model.readAgain()
        #expect(model.isOutdated)

        let reading = model.readLikeTheScreen()
        defer { reading.cancel() }
        await model.wait { !$0.isOutdated }
        #expect(model.loansByDirection != nil)
    }

    @Test("coming back after a failure reads again")
    func readsAgainOnReturn() async throws {
        let model = try await makeModelThatFailedLater(try AnaLoans.both())
        let failedAttempt = model.readAttempt

        model.comeBack()

        #expect(model.readAttempt != failedAttempt)
    }

    @Test("past midnight today is the next day, with no new read", arguments: DayChange.allCases)
    func movesToday(change: DayChange) throws {
        // 28 Dec 2026, 23:59 in Lima.
        let clock = try MovableClock("2026-12-29T04:59:00Z")
        let model = fixture.makePersonDebtsModel(loans: fixture.makeRepository(), clock: clock)
        let attempt = model.readAttempt

        try clock.move(to: "2026-12-29T05:00:00Z")
        switch change {
        case .midnight: model.dayChanged()
        case .comingBack: model.comeBack()
        }

        #expect(try model.today == .fixture("2026-12-29"))
        #expect(model.readAttempt == attempt)
    }

    /// Read once. Nobody is reading when it returns.
    private func makeReadModel(_ stored: [LoanWithPayments]) async throws -> PersonDebtsModel {
        let model = fixture.makePersonDebtsModel(loans: fixture.makeRepository(stored))
        let reading = Task { await model.observe() }
        await model.wait { $0.loansByDirection != nil }
        reading.cancel()
        await reading.value
        return model
    }

    /// Read once, and failed after. Nobody is reading when it returns.
    private func makeModelThatFailedLater(_ stored: [LoanWithPayments]) async throws -> PersonDebtsModel {
        let loans = fixture.makeRepository(stored)
        let model = fixture.makePersonDebtsModel(loans: loans)
        let reading = Task { await model.observe() }
        await model.wait { $0.loansByDirection != nil }
        loans.failLedgerReads(with: .storageFailure)
        await reading.value
        return model
    }
}
