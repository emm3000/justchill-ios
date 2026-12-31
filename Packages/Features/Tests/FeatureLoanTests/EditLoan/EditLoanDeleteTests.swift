import CoreDomain
import CoreTesting
import Testing

@testable import CoreUI
@testable import FeatureLoan

/// "Borrar" on the page of a debt, and "Deshacer" after it. `docs/product/debts.md`.
@Suite(.timeLimit(.minutes(1)))
struct EditLoanDeleteTests {
    private let fixture: LoanFixture
    private let undoing = UndoingFixture()

    init() throws {
        fixture = try LoanFixture()
    }

    @Test("it deletes the debt with its Payments, and tells what was stored and not what was changed")
    func deletesStored() async throws {
        let loans = fixture.makeRepository(try AnaLoans.both())
        let (model, observing) = await openModel(loans)
        defer { observing.cancel() }
        model.changePrincipal(to: try Amount(cents: 20_000))

        let deleted = try #require(await model.delete())

        #expect(loans.stored.loans.map(\.loan.id) == [LoanID("lunch")])
        #expect(try deleted.loan == AnaLoans.concert())
    }

    @Test(
        "the message says the name, the Total due and the Payments that went with it",
        arguments: [
            ("Entradas al concierto", 1, "Borraste Entradas al concierto, S/ 215.00, y su pago"),
            ("Entradas al concierto", 2, "Borraste Entradas al concierto, S/ 215.00, y sus 2 pagos"),
            ("", 0, "Borraste la deuda del 12 dic, S/ 215.00"),
        ])
    func saysDeleted(note: String, payments: Int, expected: String) throws {
        let loan = try LoanWithPayments.fixture(
            "a", cents: 20_000, interest: Interest(stored: 750), totalDue: 21_500, note: note, on: "2026-12-12",
            paid: Array(repeating: (1_000, "2026-12-20"), count: payments))
        let deleted = DeletedLoan(loan: loan, version: LedgerVersion(1))

        #expect(DeletedLoanText(deleted, today: fixture.today).text.withPlainSpaces == expected)
    }

    @Test("\"Deshacer\" brings back the debt and the Payment deleted with it, and not the one deleted before")
    func undoesDelete() async throws {
        let concert = try LoanWithPayments.fixture(
            "concert", cents: 18_000, note: "Entradas al concierto", on: "2026-11-22",
            paid: [(5_500, "2026-12-20"), (1_000, "2026-12-21")])
        let loans = fixture.makeRepository([concert])
        _ = try await loans.delete(PaymentID("concert-paid-2"))
        let before = loans.stored
        let (model, observing) = await openModel(loans)
        defer { observing.cancel() }

        let deleted = try #require(await model.delete())
        let text = DeletedLoanText(deleted, today: fixture.today).text
        #expect(text.withPlainSpaces == "Borraste Entradas al concierto, S/ 180.00, y su pago")
        #expect(loans.stored.loans.isEmpty)

        #expect(await undo(deleted, in: loans, saying: text) != nil)
        #expect(loans.stored == before)
        #expect(loans.stored.loan(LoanID("concert"))?.payments.map(\.id) == [PaymentID("concert-paid-1")])
    }

    @Test("after another write \"Deshacer\" is refused, and the debt stays deleted")
    func refusesLateUndo() async throws {
        let loans = fixture.makeRepository(try AnaLoans.both())
        let (model, observing) = await openModel(loans)
        defer { observing.cancel() }
        let deleted = try #require(await model.delete())
        try await loans.edit(try AnaLoans.lunch().loan, with: LoanChanges(note: Note("Cena")))

        #expect(await undo(deleted, in: loans, saying: "Borraste") == nil)

        #expect(loans.stored.loans.map(\.loan.id) == [LoanID("lunch")])
        #expect(undoing.messages.offer?.shownText == "No se pudo deshacer. Prueba otra vez")
    }

    @Test("a delete that failed says so each time, before anything else, and keeps what was changed")
    func saysDeleteFailed() async throws {
        let loans = fixture.makeRepository(try AnaLoans.both(), writeFailure: .storageFailure)
        let (model, observing) = await openModel(loans)
        defer { observing.cancel() }
        model.changePrincipal(to: try Amount(cents: 5_000))
        #expect(model.answersGiven == 1)

        #expect(await model.delete() == nil)
        #expect(await model.delete() == nil)

        #expect(model.answer?.text == "No se borró. Prueba otra vez")
        #expect(model.answersGiven == 3)
        #expect(model.edited?.principal.cents == 5_000)
        #expect(loans.stored.loans.count == 2)
    }

    @Test("a second tap while it deletes writes once, and its own delete takes nothing from the page")
    func deletesOnce() async throws {
        let (gate, opening) = AsyncStream.makeStream(of: Void.self)
        let loans = fixture.makeRepository(try AnaLoans.both(), writeGate: gate)
        let model = fixture.makeEditLoanModel(loans: loans)
        let observing = await model.open()
        let shown = model.edited

        let firstTap = Task { await model.delete() }
        await model.wait { !$0.acceptsTaps }
        #expect(await model.delete() == nil)
        #expect(loans.stored.loans.count == 2)
        opening.finish()
        #expect(await firstTap.value != nil)
        // The read ends after it has told the page of the delete.
        loans.failLedgerReads(with: .storageFailure)
        await observing.value

        #expect(loans.stored.loans.count == 1)
        #expect(model.edited == shown)
        #expect(!model.acceptsTaps)
    }

    private func openModel(_ loans: InMemoryLoanRepository) async -> (EditLoanModel, Task<Void, Never>) {
        let model = fixture.makeEditLoanModel(loans: loans)
        return (model, await model.open())
    }

    /// Nil when it was refused.
    private func undo(
        _ deleted: DeletedLoan, in loans: InMemoryLoanRepository, saying text: String
    ) async -> DeletedLoan? {
        await undoing.undo(deleted, saying: text) { () async throws(DomainError) in
            try await loans.undoDeleting(deleted)
        }
    }
}
