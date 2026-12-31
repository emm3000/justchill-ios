import CoreDomain
import CoreTesting
import Testing

@testable import CoreUI
@testable import FeatureLoan

/// "Deshacer" after a debt was saved, and the pad that it brings back. `docs/product/debts.md`, "Deshacer".
@Suite(.timeLimit(.minutes(1)))
struct NewLoanUndoneTests {
    private let fixture: LoanFixture
    /// 28 Dec 2026, 13:45 in Lima.
    private let clock: MovableClock
    private let loans: InMemoryLoanRepository
    private let undoing: UndoingFixture

    init() throws {
        fixture = try LoanFixture()
        clock = try MovableClock("2026-12-28T18:45:00Z")
        loans = fixture.makeRepository(clock: clock)
        undoing = UndoingFixture()
    }

    @Test("the debt is deleted, and its pad has all of it but the Person")
    func bringsPadBack() async throws {
        let saved = try await saveBorrowed()

        let undone = try #require(await undo(saved))

        #expect(loans.stored.loans.isEmpty)
        let model = fixture.makeNewLoanModel(undone: undone, loans: loans, clock: clock)
        #expect(model.direction == .borrowed)
        #expect(model.typedAmount.shown == "50")
        #expect(try model.day == .fixture("2026-12-27"))
        #expect(model.noteText == "Pasajes")
        #expect(model.typedInterest == TypedInterest(Interest(stored: 750)))
        #expect(model.prompt == .askPersonAgain)
    }

    @Test("it saves another debt, with a new id and the hour of the first, and two taps make one")
    func savesAgain() async throws {
        let saved = try await saveBorrowed()
        let undone = try #require(await undo(saved))
        try clock.move(to: "2026-12-28T18:47:00Z")
        let model = fixture.makeNewLoanModel(undone: undone, loans: loans, clock: clock)
        let luis = Person(name: "Luis", key: PersonKey("Luis"))

        async let first = model.save(with: luis)
        async let second = model.save(with: luis)

        #expect(await [first, second].compactMap(\.self).count == 1)
        let stored = try #require(loans.stored.loans.first?.loan)
        #expect(loans.stored.loans.count == 1)
        #expect(stored.id != saved.id)
        #expect(stored.person == luis)
        #expect(stored.lentAt == saved.lentAt)
    }

    @Test("with another day picked it keeps the hour")
    func keepsHour() async throws {
        let undone = try #require(await undo(try await saveBorrowed()))
        try clock.move(to: "2026-12-28T18:47:00Z")
        let model = fixture.makeNewLoanModel(undone: undone, loans: loans, clock: clock)

        model.pickDay(try .fixture("2026-12-20"))

        #expect(try await model.save(with: fixture.ana)?.lentAt == .fixture("2026-12-20 13:45:00"))
    }

    @Test("a debt with a Payment since is not undone, and no pad comes back")
    func refusesPaidLoan() async throws {
        let saved = try await saveBorrowed()
        let shown = try #require(loans.stored.loans(with: fixture.ana.key, .borrowed))
        let payment = PaymentDraft(
            amount: try Amount(cents: 100), method: .cash, note: .none, moment: LoanMoment())
        _ = try await loans.add(payment, to: shown)

        #expect(await undo(saved) == nil)

        #expect(loans.stored.loans.count == 1)
        #expect(undoing.messages.offer?.shownText == "No se pudo deshacer. Prueba otra vez")
    }

    @Test("the Person of that debt goes first, also with no debt left")
    func offersPersonFirst() async throws {
        let undone = try #require(await undo(try await saveBorrowed()))
        let luis = try LoanWithPayments.fixture("luis", person: "Luis", cents: 100, on: "2026-12-02")
        let model = fixture.makeNewLoanModel(undone: undone, loans: fixture.makeRepository([luis]))
        let observing = await model.open()
        defer { observing.cancel() }

        #expect(model.people.map(\.name) == ["Ana Torres", "Luis"])
    }

    @Test("without its Amount it asks for one, and with another it says again that nothing is saved")
    func asksAgain() async throws {
        let undone = try #require(await undo(try await saveBorrowed()))
        let model = fixture.makeNewLoanModel(undone: undone, loans: loans)

        model.clear()
        #expect(model.prompt == .askAmount)
        model.type(.two)

        #expect(model.prompt == .askPersonAgain)
    }

    /// S/ 50.00 that Ana lent on 27 December, noted at 13:45.
    private func saveBorrowed() async throws -> Loan {
        let model = fixture.makeNewLoanModel(loans: loans, clock: clock)
        model.change(to: .borrowed)
        model.type(.five, .zero)
        model.pickDay(try .fixture("2026-12-27"))
        model.changeNote(to: "Pasajes")
        model.changeInterest(to: "7.5")
        return try #require(await model.save(with: fixture.ana))
    }

    /// What the pad that comes back is given. Nil when it was refused.
    private func undo(_ saved: Loan) async -> Loan? {
        await undoing.undo(saved, saying: SavedLoanText(saved).text) { [loans] () async throws(DomainError) in
            try await loans.undoAdding(saved)
        }
    }
}
