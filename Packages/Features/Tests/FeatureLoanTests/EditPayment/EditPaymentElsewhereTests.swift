import CoreDomain
import CoreTesting
import Testing

@testable import FeatureLoan

/// A Payment that changes, or cannot be read, while its page is open.
/// `docs/product/debts.md`, "The pages that edit".
@Suite(.timeLimit(.minutes(1)))
struct EditPaymentElsewhereTests {
    private let fixture: LoanFixture
    private let loans: InMemoryLoanRepository
    private let concert: LoanWithPayments
    private let payment: Payment

    init() throws {
        fixture = try LoanFixture()
        loans = fixture.makeRepository(try AnaLoans.both())
        concert = try AnaLoans.concert()
        payment = concert.payments[0]
    }

    @Test("the values not touched take the new ones, and the touched one stays")
    func takesUntouchedValues() async throws {
        let (model, observing) = await openModel()
        defer { observing.cancel() }
        model.changeAmount(to: try Amount(cents: 6_000))

        try await loans.edit(payment, with: PaymentChanges(amount: try Amount(cents: 5_000), method: .transfer))
        await model.wait { $0.edited?.method == .transfer }

        #expect(model.edited?.amount.cents == 6_000)
        #expect(await model.save())
        #expect(loans.stored.loan(concert.loan.id)?.payments.map(\.amount.cents) == [6_000])
        #expect(loans.stored.loan(concert.loan.id)?.payments.map(\.method) == [.transfer])
    }

    @Test("a changed value that is stored elsewhere meanwhile is no change any more")
    func forgetsWhatIsStored() async throws {
        let (model, observing) = await openModel()
        defer { observing.cancel() }
        model.pick(.transfer)

        try await loans.edit(payment, with: PaymentChanges(method: .transfer))
        await model.wait { !$0.hasChanges }
        let stored = try #require(loans.stored.loan(concert.loan.id)?.payment(payment.id))
        try await loans.edit(stored, with: PaymentChanges(method: .cash))

        await model.wait { $0.edited?.method == .cash }
    }

    @Test("a change that the page was not told of writes nothing, and it shows the new value with what was typed")
    func refusesChangedPayment() async throws {
        let model = fixture.makeEditPaymentModel(loans: loans)
        await model.openOnce()
        model.changeNote(to: "Yape")
        try await loans.edit(payment, with: PaymentChanges(method: .transfer))
        let changed = loans.stored

        #expect(await model.save() == false)

        #expect(loans.stored == changed)
        #expect(
            model.answer?.text(today: model.today)
                == "Algo cambió mientras editabas el pago y no se guardó. Revisa y prueba otra vez")
        #expect(model.answersGiven == 1)
        #expect(model.edited?.method == .transfer)
        #expect(model.edited?.note == "Yape")
        #expect(await model.save())
    }

    @Test("an Amount that no longer fits writes nothing, and what its debt can take goes before \"Algo cambió\"")
    func refusesWhatNoLongerFits() async throws {
        let model = fixture.makeEditPaymentModel(loans: loans)
        await model.openOnce()
        model.changeAmount(to: try Amount(cents: 18_000))
        try await loans.edit(concert.loan, with: LoanChanges(principal: try Amount(cents: 17_000)))
        let changed = loans.stored

        #expect(await model.save() == false)

        #expect(loans.stored == changed)
        #expect(!model.canSave)
        #expect(
            model.answer?.text(today: model.today).withPlainSpaces
                == "En Entradas al concierto caben S/ 170.00. Lo demás, anótalo como otro pago")
        #expect(model.answersGiven == 1)
    }

    @Test("a debt that gets smaller before the tap says the same, and is an answer too")
    func saysWhatNoLongerFits() async throws {
        let (model, observing) = await openModel()
        defer { observing.cancel() }
        model.changeAmount(to: try Amount(cents: 18_000))
        #expect(model.answer == nil)

        try await loans.edit(concert.loan, with: LoanChanges(principal: try Amount(cents: 17_000)))
        await model.wait { $0.answer != nil }

        #expect(model.answer == (try .aboveRoom(Amount(cents: 17_000), in: #require(model.edited).loan.loan)))
        #expect(model.answersGiven == 1)
    }

    @Test("a Payment that went with its debt is gone, and shows as it is stored if it comes back")
    func saysItIsGone() async throws {
        let (model, observing) = await openModel()
        defer { observing.cancel() }
        model.changeNote(to: "Yape")

        let deleted = try await loans.delete(concert.loan.id)
        await model.wait { $0.phase == .gone }
        #expect(!model.hasChanges)
        try await loans.undoDeleting(deleted)
        await model.wait { $0.edited != nil }

        #expect(!model.hasChanges)
        #expect(model.noteText.isEmpty)
    }

    @Test("a save or a delete of a Payment that is no longer there says that it is gone", arguments: [true, false])
    func saysGoneAfterTry(saves: Bool) async throws {
        let model = fixture.makeEditPaymentModel(loans: loans)
        await model.openOnce()
        model.pick(.transfer)
        _ = try await loans.delete(payment.id)

        if saves { #expect(await model.save() == false) } else { #expect(await model.delete() == nil) }

        #expect(model.phase == .gone)
        #expect(model.answer == nil)
        #expect(!model.hasChanges)
    }

    @Test("a first read that fails says so each time, and \"Reintentar\" reads again")
    func saysReadFailed() async {
        let model = fixture.makeEditPaymentModel(loans: fixture.makeRepository(ledgerFailure: .storageFailure))

        await model.observe()
        #expect(model.phase == .failed)
        model.readAgain()
        #expect(model.phase == .loading)
        await model.observe()

        #expect(model.failedReads == 2)
    }

    @Test("a later read that fails says nothing, and the next thing the person does reads again")
    func readsAgainLater() async throws {
        let model = fixture.makeEditPaymentModel(loans: loans)
        let observing = await model.open()

        loans.failLedgerReads(with: .storageFailure)
        await observing.value
        #expect(model.edited != nil)
        #expect(model.failedReads == 0)
        #expect(model.readAttempt == 1)
        model.pick(.transfer)

        #expect(model.readAttempt == 2)
    }

    private func openModel() async -> (EditPaymentModel, Task<Void, Never>) {
        let model = fixture.makeEditPaymentModel(loans: loans)
        return (model, await model.open())
    }
}
