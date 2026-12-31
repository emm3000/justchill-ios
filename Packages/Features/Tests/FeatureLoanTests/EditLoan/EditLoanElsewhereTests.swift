import CoreDomain
import CoreTesting
import Testing

@testable import FeatureLoan

/// A debt that changes, or cannot be read, while its page is open. `docs/product/debts.md`, "The pages that edit".
@Suite(.timeLimit(.minutes(1)))
struct EditLoanElsewhereTests {
    private static let changedElsewhere =
        "Algo cambió mientras editabas la deuda y no se guardó. Revisa y prueba otra vez"

    private let fixture: LoanFixture
    private let loans: InMemoryLoanRepository
    private let concert: Loan

    init() throws {
        fixture = try LoanFixture()
        loans = fixture.makeRepository(try AnaLoans.both())
        concert = try AnaLoans.concert().loan
    }

    @Test("the values not touched take the new ones, and the touched one stays")
    func takesUntouchedValues() async throws {
        let (model, observing) = await openModel()
        defer { observing.cancel() }
        model.changeNote(to: "Pasajes")

        try await loans.edit(concert, with: LoanChanges(principal: try Amount(cents: 17_000), note: Note("Cena")))
        await model.wait { $0.edited?.principal.cents == 17_000 }

        #expect(model.noteText == "Pasajes")
        #expect(await model.save())
        #expect(loans.stored.loan(concert.id)?.loan.principal.cents == 17_000)
        #expect(loans.stored.loan(concert.id)?.loan.note == "Pasajes")
    }

    @Test("a changed value that is stored elsewhere meanwhile is no change any more")
    func forgetsWhatIsStored() async throws {
        let (model, observing) = await openModel()
        defer { observing.cancel() }
        model.changePrincipal(to: try Amount(cents: 17_000))

        try await loans.edit(concert, with: LoanChanges(principal: try Amount(cents: 17_000)))
        await model.wait { !$0.hasChanges }
        try await loans.edit(
            #require(loans.stored.loan(concert.id)).loan, with: LoanChanges(principal: try Amount(cents: 16_000)))

        await model.wait { $0.edited?.principal.cents == 16_000 }
    }

    @Test("a change that the page was not told of writes nothing, and it shows the new value with what was typed")
    func refusesChangedLoan() async throws {
        let model = fixture.makeEditLoanModel(loans: loans)
        await model.openOnce()
        model.changeNote(to: "Pasajes")
        try await loans.edit(concert, with: LoanChanges(principal: try Amount(cents: 17_000)))
        let changed = loans.stored

        #expect(await model.save() == false)

        #expect(loans.stored == changed)
        #expect(model.answer?.text == Self.changedElsewhere)
        #expect(model.answersGiven == 1)
        #expect(model.edited?.principal.cents == 17_000)
        #expect(model.noteText == "Pasajes")
        #expect(await model.save())
    }

    @Test("a value that no longer fits writes nothing, and what is left to change goes before \"Algo cambió\"")
    func refusesWhatNoLongerFits() async throws {
        let model = fixture.makeEditLoanModel(loans: loans)
        await model.openOnce()
        model.changePrincipal(to: try Amount(cents: 9_000))
        try await pay(4_500)
        let changed = loans.stored

        #expect(await model.save() == false)

        #expect(loans.stored == changed)
        #expect(!model.canSave)
        #expect(model.answer?.text.withPlainSpaces == "Ana ya te dio S/ 100.00. La deuda no puede ser menor")
        #expect(model.answersGiven == 1)
    }

    @Test("a Payment that arrives before the tap says the same, and is an answer too")
    func saysWhatNoLongerFits() async throws {
        let (model, observing) = await openModel()
        defer { observing.cancel() }
        model.changePrincipal(to: try Amount(cents: 9_000))
        #expect(model.answer == nil)

        try await pay(4_500)
        await model.wait { $0.answer != nil }

        #expect(model.answer?.text.withPlainSpaces == "Ana ya te dio S/ 100.00. La deuda no puede ser menor")
        #expect(model.answersGiven == 1)
    }

    @Test("a debt deleted elsewhere is gone with what was changed, and shows as it is stored if it comes back")
    func saysItIsGone() async throws {
        let (model, observing) = await openModel()
        defer { observing.cancel() }
        model.changeNote(to: "Pasajes")

        let deleted = try await loans.delete(concert.id)
        await model.wait { $0.phase == .gone }
        #expect(!model.hasChanges)
        try await loans.undoDeleting(deleted)
        await model.wait { $0.edited != nil }

        #expect(!model.hasChanges)
        #expect(model.noteText == "Entradas al concierto")
    }

    @Test("a save or a delete of a debt that is no longer there says that it is gone", arguments: [true, false])
    func saysGoneAfterTry(saves: Bool) async throws {
        let model = fixture.makeEditLoanModel(loans: loans)
        await model.openOnce()
        model.changeNote(to: "Pasajes")
        _ = try await loans.delete(concert.id)

        if saves { #expect(await model.save() == false) } else { #expect(await model.delete() == nil) }

        #expect(model.phase == .gone)
        #expect(model.answer == nil)
        #expect(!model.hasChanges)
        #expect(model.acceptsTaps)
    }

    @Test("a first read that fails says so each time, and \"Reintentar\" reads again")
    func saysReadFailed() async {
        let failing = fixture.makeRepository(ledgerFailure: .storageFailure)
        let model = fixture.makeEditLoanModel(loans: failing)
        #expect(model.phase == .loading)

        await model.observe()
        #expect(model.phase == .failed)
        model.readAgain()
        #expect(model.phase == .loading)
        #expect(model.readAttempt == 2)
        await model.observe()

        #expect(model.failedReads == 2)
    }

    @Test("a later read that fails says nothing, and the next thing the person does reads again")
    func readsAgainLater() async throws {
        let model = fixture.makeEditLoanModel(loans: loans)
        let observing = await model.open()

        loans.failLedgerReads(with: .storageFailure)
        await observing.value
        #expect(model.edited != nil)
        #expect(model.failedReads == 0)
        #expect(model.readAttempt == 1)
        model.changeNote(to: "Pasajes")

        #expect(model.readAttempt == 2)
    }

    private func openModel() async -> (EditLoanModel, Task<Void, Never>) {
        let model = fixture.makeEditLoanModel(loans: loans)
        return (model, await model.open())
    }

    /// Ana pays the oldest debt, which is the one on the page.
    private func pay(_ cents: Int64) async throws {
        let ana = try #require(loans.stored.loans(with: fixture.ana.key, .lent))
        let draft = PaymentDraft(amount: try Amount(cents: cents), method: .cash, note: .none, moment: LoanMoment())
        _ = try await loans.add(draft, to: ana)
    }
}
