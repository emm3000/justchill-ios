import CoreDomain
import CoreTesting
import Testing

@testable import FeatureTransaction

/// `docs/product/accounts.md`, "From the pad and from the page of a Movement".
@Suite(.timeLimit(.minutes(1)))
struct AmountPadNewAccountTests {
    private let fixture: AmountPadFixture
    private let plin: SuggestedAccount
    private let bbva: SuggestedAccount

    init() throws {
        fixture = try AmountPadFixture()
        let suggested = [Account]().missingSuggestions
        plin = try #require(suggested.first { $0.name == "Plin" })
        bbva = try #require(suggested.first { $0.name == "BBVA" })
    }

    @Test("the ones already there are not suggested")
    func suggestsMissing() async {
        let model = fixture.makeModel()
        let observing = await model.open()
        defer { observing.cancel() }

        #expect(
            model.suggestions.map(\.account.name)
                == ["Yape", "Plin", "Tarjeta de crédito", "Interbank", "BBVA", "Scotiabank"])
    }

    @Test("a tap adds it and picks it, and saves no Movement")
    func addsAndPicks() async {
        let accounts = makeAccounts()
        let movements = InMemoryMovementRepository()
        let model = fixture.makeModel(accounts: accounts, movements: movements)
        let observing = await model.open()
        defer { observing.cancel() }
        model.type(.one, .eight)

        let outcome = await model.add(plin)

        #expect(accounts.stored.map(\.name) == ["Efectivo", "BCP", "Plin"])
        #expect(outcome == accounts.stored.last.map { .added($0) })
        #expect(model.account == accounts.stored.last)
        #expect(model.typedAmount.shown == "18")
        #expect(movements.stored.isEmpty)
    }

    @Test("while one is being added, a tap on another or on the same one does nothing")
    func addsOneAtATime() async {
        let (gate, opening) = AsyncStream<Void>.makeStream()
        let accounts = makeAccounts(writeGate: gate)
        let model = fixture.makeModel(accounts: accounts)
        let observing = await model.open()
        defer { observing.cancel() }

        let first = Task { await model.add(plin) }
        await model.wait { $0.suggestions.contains { $0.isTapped } }
        // They return at once: were they to write, they would wait here for ever.
        #expect(await model.add(bbva) == nil)
        #expect(await model.add(plin) == nil)
        opening.finish()
        _ = await first.value

        #expect(accounts.stored.map(\.name) == ["Efectivo", "BCP", "Plin"])
    }

    @Test("once one was added, a tap on another does nothing until the choice is gone")
    func addsOneForEachChoice() async {
        let accounts = makeAccounts()
        let model = fixture.makeModel(accounts: accounts)
        let observing = await model.open()
        defer { observing.cancel() }

        _ = await model.add(plin)
        #expect(await model.add(bbva) == nil)
        #expect(model.account?.name == "Plin")
        model.accountChoiceClosed()
        _ = await model.add(bbva)

        #expect(accounts.stored.map(\.name) == ["Efectivo", "BCP", "Plin", "BBVA"])
    }

    @Test("one that ends after the choice is gone does not stop the next choice")
    func addsInNextChoice() async {
        let (gate, opening) = AsyncStream<Void>.makeStream()
        let accounts = makeAccounts(writeGate: gate)
        let model = fixture.makeModel(accounts: accounts)
        let observing = await model.open()
        defer { observing.cancel() }

        let first = Task { await model.add(plin) }
        await model.wait { $0.suggestions.contains { $0.isTapped } }
        model.accountChoiceClosed()
        opening.finish()
        _ = await first.value
        _ = await model.add(bbva)

        #expect(accounts.stored.map(\.name) == ["Efectivo", "BCP", "Plin", "BBVA"])
    }

    @Test("one that takes long to be added gives way to an Account picked after the tap")
    func keepsLaterPick() async {
        let (gate, opening) = AsyncStream<Void>.makeStream()
        let model = fixture.makeModel(accounts: makeAccounts(writeGate: gate))
        let observing = await model.open()
        defer { observing.cancel() }

        let adding = Task { await model.add(plin) }
        await model.wait { $0.suggestions.contains { $0.isTapped } }
        model.pick(fixture.bankAccount.id)
        opening.finish()
        _ = await adding.value

        #expect(model.account == fixture.bankAccount)
        #expect(model.allAccounts.last?.name == "Plin")
    }

    @Test("one that was not added is said until the choice closes, and can be tapped again")
    func saysFailure() async {
        let accounts = makeAccounts(writeFailure: .storageFailure)
        let model = fixture.makeModel(accounts: accounts)
        let observing = await model.open()
        defer { observing.cancel() }

        #expect(await model.add(plin) == .failed)
        #expect(model.hasAddFailed)
        #expect(await model.add(plin) == .failed)
        #expect(model.hasAddFailed)
        #expect(model.account == fixture.cashAccount)
        model.accountChoiceClosed()
        #expect(!model.hasAddFailed)
        accounts.stopFailing()
        _ = await model.add(plin)

        #expect(model.account?.name == "Plin")
    }

    @Test("the one the form added is picked before any read brings it, and a tap on a Category saves with it")
    func picksFromForm() async {
        let movements = InMemoryMovementRepository()
        let model = fixture.makeModel(movements: movements)
        let observing = await model.open()
        defer { observing.cancel() }
        model.type(.one, .eight)
        let arequipa = Account(id: AccountID("arequipa"), name: "Caja Arequipa", type: .bank)

        model.pickAdded(arequipa)
        #expect(model.account == arequipa)
        _ = await model.save(in: fixture.food.id)

        #expect(movements.stored.map(\.accountID) == [arequipa.id])
    }

    @Test("with no Account a tap saves nothing and says so, each time, until there is one")
    func asksForAccount() async {
        let movements = InMemoryMovementRepository()
        let model = fixture.makeModel(accounts: InMemoryAccountRepository(accounts: []), movements: movements)
        let observing = await model.open()
        defer { observing.cancel() }

        _ = await model.save(in: fixture.food.id)
        #expect(model.prompt == .missingAmount)
        model.type(.five)
        #expect(model.prompt == .askCategory)
        _ = await model.save(in: fixture.food.id)
        #expect(model.prompt == .missingAccount)
        _ = await model.save(in: nil)
        #expect(model.prompt == .missingAccount)
        #expect(movements.stored.isEmpty)

        _ = await model.add(plin)

        #expect(model.prompt == .askCategory)
        #expect(await model.save(in: fixture.food.id) != nil)
    }

    @Test("with no Account its detail offers to create one")
    func speaksNoAccount() {
        let details = PadDetails(
            accountName: nil, dayText: "Hoy", note: "", onAccount: {}, onDay: {}, onNote: {})

        #expect(details.spokenAccount == "Crear cuenta")
    }

    private func makeAccounts(
        writeFailure: DomainError? = nil, writeGate: AsyncStream<Void>? = nil
    ) -> InMemoryAccountRepository {
        InMemoryAccountRepository(
            accounts: [fixture.cashAccount, fixture.bankAccount], writeFailure: writeFailure, writeGate: writeGate)
    }
}
