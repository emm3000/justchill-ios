import CoreDomain
import CoreTesting
import Testing

@testable import CoreUI
@testable import FeatureLoan

/// "Borrar" on the page of a Payment, and "Deshacer" after it. `docs/product/debts.md`.
@Suite(.timeLimit(.minutes(1)))
struct EditPaymentDeleteTests {
    private let fixture: LoanFixture
    private let undoing = UndoingFixture()

    init() throws {
        fixture = try LoanFixture()
    }

    @Test("it deletes only that Payment, and \"Deshacer\" brings it back as it was stored")
    func undoesDelete() async throws {
        let loans = fixture.makeRepository(try AnaLoans.both())
        let before = loans.stored
        let (model, observing) = await openModel(loans)
        defer { observing.cancel() }
        model.pick(.transfer)

        let deleted = try #require(await model.delete())
        #expect(loans.stored.loans.count == 2)
        #expect(loans.stored.total(.lent)?.cents == 30_000)

        #expect(await undo(deleted, in: loans) != nil)
        #expect(loans.stored == before)
    }

    @Test("after another write \"Deshacer\" is refused, and the Payment stays deleted")
    func refusesLateUndo() async throws {
        let loans = fixture.makeRepository(try AnaLoans.both())
        let (model, observing) = await openModel(loans)
        defer { observing.cancel() }
        let deleted = try #require(await model.delete())
        _ = try await loans.delete(LoanID("lunch"))

        #expect(await undo(deleted, in: loans) == nil)

        #expect(loans.stored.total(.lent)?.cents == 18_000)
        #expect(undoing.messages.offer?.shownText == "No se pudo deshacer. Prueba otra vez")
    }

    @Test(
        "the message says the Amount and the debt",
        arguments: [
            ("Entradas al concierto", "Borraste el pago de S/ 55.00 de Entradas al concierto"),
            ("", "Borraste el pago de S/ 55.00 de la deuda del 12 dic"),
        ])
    func saysDeleted(note: String, expected: String) throws {
        let loan = try LoanWithPayments.fixture(
            "a", cents: 18_000, note: note, on: "2026-12-12", paid: [(5_500, "2026-12-20")])
        let deleted = DeletedPayment(payment: loan.payments[0], loan: loan.loan, version: LedgerVersion(1))

        #expect(DeletedLoanText(deleted, today: fixture.today).text.withPlainSpaces == expected)
    }

    @Test("a delete that failed says so each time, before anything else")
    func saysDeleteFailed() async throws {
        let loans = fixture.makeRepository(try AnaLoans.both(), writeFailure: .storageFailure)
        let (model, observing) = await openModel(loans)
        defer { observing.cancel() }
        model.changeAmount(to: try Amount(cents: 18_001))

        #expect(await model.delete() == nil)
        #expect(await model.delete() == nil)

        #expect(model.answer?.text(today: model.today) == "No se borró. Prueba otra vez")
        #expect(model.answersGiven == 3)
        #expect(model.edited?.amount.cents == 18_001)
    }

    @Test("a second tap while it deletes writes once, and its own delete takes nothing from the page")
    func deletesOnce() async throws {
        let (gate, opening) = AsyncStream.makeStream(of: Void.self)
        let loans = fixture.makeRepository(try AnaLoans.both(), writeGate: gate)
        let model = fixture.makeEditPaymentModel(loans: loans)
        let observing = await model.open()
        let shown = model.edited

        let firstTap = Task { await model.delete() }
        await model.wait { !$0.acceptsTaps }
        #expect(await model.delete() == nil)
        #expect(loans.stored.total(.lent)?.cents == 24_500)
        opening.finish()
        #expect(await firstTap.value != nil)
        // The read ends after it has told the page of the delete.
        loans.failLedgerReads(with: .storageFailure)
        await observing.value

        #expect(model.edited == shown)
        #expect(!model.acceptsTaps)
    }

    private func openModel(_ loans: InMemoryLoanRepository) async -> (EditPaymentModel, Task<Void, Never>) {
        let model = fixture.makeEditPaymentModel(loans: loans)
        return (model, await model.open())
    }

    /// Nil when it was refused.
    private func undo(_ deleted: DeletedPayment, in loans: InMemoryLoanRepository) async -> DeletedPayment? {
        await undoing.undo(deleted, saying: DeletedLoanText(deleted, today: fixture.today).text) {
            () async throws(DomainError) in
            try await loans.undoDeleting(deleted)
        }
    }
}
