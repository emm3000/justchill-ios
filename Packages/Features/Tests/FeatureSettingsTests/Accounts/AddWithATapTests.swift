import CoreDomain
import CoreTesting
import Testing

@testable import FeatureSettings

/// `docs/product/accounts.md`, "Adding one" and "The list and adding".
@Suite(.timeLimit(.minutes(1)))
struct AddWithATapTests {
    private let fixture: AccountsFixture

    init() throws {
        fixture = try AccountsFixture()
    }

    @Test("a tap creates the Account with the name and the type of the suggestion")
    func createsAccount() async throws {
        let accounts = fixture.makeRepository()
        let (model, reading) = await openPage(accounts)
        defer { reading.cancel() }

        await model.add(fixture.plin)

        let added = try #require(accounts.stored.last)
        #expect(added.name == "Plin")
        #expect(added.type == .wallet)
    }

    @Test("the one that was tapped stays in its place, marked, and its Account goes apart")
    func movesNoSuggestion() async {
        let (model, reading) = await openPage(fixture.makeRepository())
        defer { reading.cancel() }

        await model.add(fixture.plin)
        await model.wait { $0.contents?.justAdded.isEmpty == false }

        #expect(model.contents?.suggestedNames == ["Plin", "Tarjeta de crédito", "Interbank", "BBVA", "Scotiabank"])
        #expect(model.contents?.tappedNames == ["Plin"])
        #expect(model.contents?.justAddedNames == ["Plin"])
        #expect(model.contents?.listedNames == ["Efectivo", "Yape", "BCP"])
    }

    @Test("the next time the page opens it is in the list, and is not suggested")
    func joinsListOnNextOpening() async {
        let accounts = fixture.makeRepository()
        let (model, reading) = await openPage(accounts)
        await model.add(fixture.plin)
        reading.cancel()

        let (nextModel, nextReading) = await openPage(accounts)
        defer { nextReading.cancel() }

        #expect(nextModel.contents?.listedNames == ["Efectivo", "Yape", "BCP", "Plin"])
        #expect(nextModel.contents?.suggestedNames == ["Tarjeta de crédito", "Interbank", "BBVA", "Scotiabank"])
    }

    @Test("once the form changed something, it joins the list and leaves the suggestions")
    func joinsListAfterForm() async {
        let (model, reading) = await openPage(fixture.makeRepository())
        defer { reading.cancel() }
        await model.add(fixture.plin)
        await model.wait { $0.contents?.justAdded.isEmpty == false }

        model.formFinished(adding: nil)

        #expect(model.contents?.listedNames == ["Efectivo", "Yape", "BCP", "Plin"])
        #expect(model.contents?.justAddedNames == [])
        #expect(model.contents?.suggestedNames == ["Tarjeta de crédito", "Interbank", "BBVA", "Scotiabank"])
    }

    @Test("two different ones tapped at once are both added")
    func addsTwo() async {
        let (gate, opening) = AsyncStream<Void>.makeStream()
        let accounts = fixture.makeRepository(writeGate: gate)
        let (model, reading) = await openPage(accounts)
        defer { reading.cancel() }

        let first = Task { await model.add(fixture.plin) }
        let second = Task { await model.add(fixture.bbva) }
        await model.wait { $0.contents?.tappedNames == ["Plin", "BBVA"] }
        opening.finish()
        _ = await first.value
        _ = await second.value

        #expect(Set(accounts.stored.map(\.name)) == ["Efectivo", "Yape", "BCP", "Plin", "BBVA"])
    }

    @Test("a second tap on the same one while it is being added writes once")
    func addsOnce() async {
        let (gate, opening) = AsyncStream<Void>.makeStream()
        let accounts = fixture.makeRepository(writeGate: gate)
        let (model, reading) = await openPage(accounts)
        defer { reading.cancel() }

        let first = Task { await model.add(fixture.plin) }
        await model.wait { $0.contents?.tappedNames == ["Plin"] }
        // It returns at once: were it to write, it would wait here for ever.
        await model.add(fixture.plin)
        opening.finish()
        _ = await first.value

        #expect(accounts.stored.map(\.name) == ["Efectivo", "Yape", "BCP", "Plin"])
    }

    @Test("one that could not be added is said, and can be tapped again")
    func saysFailure() async {
        let (model, reading) = await openPage(fixture.makeRepository(writeFailure: .storageFailure))
        defer { reading.cancel() }

        await model.add(fixture.plin)

        #expect(model.hasAddFailed)
        #expect(model.contents?.tappedNames == [])
    }

    @Test("the failure leaves with the next tap")
    func forgetsFailureOnTap() async {
        let accounts = fixture.makeRepository(writeFailure: .storageFailure)
        let (model, reading) = await openPage(accounts)
        defer { reading.cancel() }
        await model.add(fixture.plin)
        accounts.stopFailing()

        await model.add(fixture.plin)

        #expect(!model.hasAddFailed)
        #expect(accounts.stored.map(\.name) == ["Efectivo", "Yape", "BCP", "Plin"])
    }

    @Test("the failure leaves when the form opens")
    func forgetsFailureOnForm() async {
        let (model, reading) = await openPage(fixture.makeRepository(writeFailure: .storageFailure))
        defer { reading.cancel() }
        await model.add(fixture.plin)

        model.formOpened()

        #expect(!model.hasAddFailed)
    }

    @Test("a name that was taken meanwhile adds nothing, and nothing is said")
    func ignoresTakenName() async {
        let (model, reading) = await openPage(fixture.makeRepository(writeFailure: .accountNameTaken))
        defer { reading.cancel() }

        await model.add(fixture.plin)

        #expect(!model.hasAddFailed)
        #expect(model.contents?.tappedNames == [])
    }

    @Test("with no Account before, one added with a tap does not join the list")
    func keepsEmptyPage() async {
        let (model, reading) = await openPage(InMemoryAccountRepository(accounts: []))
        defer { reading.cancel() }

        await model.add(fixture.plin)
        await model.wait { $0.contents?.justAdded.isEmpty == false }

        #expect(model.contents?.listed == [])
        #expect(model.contents?.suggestions.count == 8)
    }

    @Test("another add that ends with its name taken leaves the failure of the first")
    func keepsFailureOnTakenName() async {
        let (firstFailed, secondFailed, model) = await addTwoAtOnce(secondFailure: .accountNameTaken)

        #expect(firstFailed)
        #expect(!secondFailed)
        #expect(model.hasAddFailed)
    }

    @Test("another add that ends well leaves the failure of the first, and has none to say again")
    func keepsFailureOnSuccess() async {
        let (firstFailed, secondFailed, model) = await addTwoAtOnce(secondFailure: nil)

        #expect(firstFailed)
        #expect(!secondFailed)
        #expect(model.hasAddFailed)
    }

    /// Plin and BBVA are tapped at once. Plin ends first, and fails.
    private func addTwoAtOnce(secondFailure: DomainError?) async -> (Bool, Bool, AccountsModel) {
        let (firstGate, firstEnd) = AsyncStream<Void>.makeStream()
        let (secondGate, secondEnd) = AsyncStream<Void>.makeStream()
        let (model, reading) = await openPage(
            AddsByName(
                base: fixture.makeRepository(),
                endings: [
                    "Plin": AddsByName.Ending(gate: firstGate, failure: .storageFailure),
                    "BBVA": AddsByName.Ending(gate: secondGate, failure: secondFailure),
                ]))
        defer { reading.cancel() }
        let first = Task { await model.add(fixture.plin) }
        let second = Task { await model.add(fixture.bbva) }
        await model.wait { $0.contents?.tappedNames == ["Plin", "BBVA"] }
        firstEnd.finish()
        let firstFailed = await first.value
        secondEnd.finish()
        return (firstFailed, await second.value, model)
    }

    /// The caller cancels the reading.
    private func openPage(_ accounts: any AccountRepository) async -> (AccountsModel, Task<Void, Never>) {
        let model = AccountsModel(accounts: accounts)
        let reading = Task { await model.observe() }
        await model.wait { $0.contents != nil }
        return (model, reading)
    }
}
