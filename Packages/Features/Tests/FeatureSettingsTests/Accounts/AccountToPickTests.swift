import CoreDomain
import CoreTesting
import Testing

@testable import FeatureSettings

@Suite(.timeLimit(.minutes(1)))
struct AccountToPickTests {
    private let fixture: AccountsFixture

    init() throws {
        fixture = try AccountsFixture()
    }

    @Test("one added with a tap is picked")
    func picksTapped() async {
        let (model, reading) = await openPage(fixture.makeRepository())
        defer { reading.cancel() }
        #expect(model.accountToPick == nil)

        await model.add(fixture.plin)

        #expect(model.accountToPick?.name == "Plin")
    }

    @Test("with two taps it waits for both, and picks the last one added")
    func waitsForBoth() async {
        let (model, afterFirst) = await addTwoAtOnce(firstFailure: nil, secondFailure: nil)

        #expect(afterFirst == nil)
        #expect(model.accountToPick?.name == "BBVA")
    }

    @Test(
        "with two taps, if either fails nothing is picked",
        arguments: [(.storageFailure, nil), (nil, .storageFailure)] as [(DomainError?, DomainError?)])
    func picksNothingAfterFailure(firstFailure: DomainError?, secondFailure: DomainError?) async {
        let (model, afterFirst) = await addTwoAtOnce(firstFailure: firstFailure, secondFailure: secondFailure)

        #expect(afterFirst == nil)
        #expect(model.accountToPick == nil)
        #expect(model.hasAddFailed)
    }

    @Test(
        "what was added beside a failure is not picked by opening the form, which forgets the failure, and closing it",
        arguments: [(.storageFailure, nil), (nil, .storageFailure)] as [(DomainError?, DomainError?)])
    func picksNothingAfterClosingForm(firstFailure: DomainError?, secondFailure: DomainError?) async {
        let (model, _) = await addTwoAtOnce(firstFailure: firstFailure, secondFailure: secondFailure)

        model.formOpened()
        model.formClosed()

        #expect(!model.hasAddFailed)
        #expect(model.accountToPick == nil)
    }

    @Test("after a failure, the next one added is picked")
    func picksAfterFailure() async {
        let accounts = fixture.makeRepository(writeFailure: .storageFailure)
        let (model, reading) = await openPage(accounts)
        defer { reading.cancel() }
        await model.add(fixture.plin)
        accounts.stopFailing()

        await model.add(fixture.plin)

        #expect(model.accountToPick?.name == "Plin")
    }

    @Test("the one the form added is picked once the form is gone")
    func picksFromForm() async throws {
        let (model, reading) = await openPage(fixture.makeRepository())
        defer { reading.cancel() }
        model.formOpened()
        let form = model.makeFormModel(for: nil)
        form.changeName(to: "Caja Arequipa")

        #expect(await form.save())
        let added = try #require(form.added)
        model.formFinished(adding: added)
        #expect(model.accountToPick == nil)
        model.formClosed()

        #expect(model.accountToPick == added)
        #expect(added.name == "Caja Arequipa")
        #expect(added.type == .bank)
    }

    @Test("changing or deleting one in the form, or closing it, picks nothing")
    func picksNothingFromOtherChanges() async {
        let (model, reading) = await openPage(fixture.makeRepository())
        defer { reading.cancel() }
        model.formOpened()
        let form = model.makeFormModel(for: fixture.bcp)
        form.pick(.wallet)

        #expect(await form.save())
        #expect(form.added == nil)
        model.formFinished(adding: form.added)
        model.formClosed()

        #expect(model.accountToPick == nil)
    }

    private func addTwoAtOnce(
        firstFailure: DomainError?, secondFailure: DomainError?
    ) async -> (AccountsModel, Account?) {
        let (firstGate, firstEnd) = AsyncStream<Void>.makeStream()
        let (secondGate, secondEnd) = AsyncStream<Void>.makeStream()
        let (model, reading) = await openPage(
            AddsByName(
                base: fixture.makeRepository(),
                endings: [
                    "Plin": AddsByName.Ending(gate: firstGate, failure: firstFailure),
                    "BBVA": AddsByName.Ending(gate: secondGate, failure: secondFailure),
                ]))
        defer { reading.cancel() }
        let first = Task { await model.add(fixture.plin) }
        let second = Task { await model.add(fixture.bbva) }
        await model.wait { $0.contents?.tappedNames == ["Plin", "BBVA"] }
        firstEnd.finish()
        _ = await first.value
        let afterFirst = model.accountToPick
        secondEnd.finish()
        _ = await second.value
        return (model, afterFirst)
    }

    private func openPage(_ accounts: any AccountRepository) async -> (AccountsModel, Task<Void, Never>) {
        let model = AccountsModel(accounts: accounts)
        let reading = Task { await model.observe() }
        await model.wait { $0.contents != nil }
        return (model, reading)
    }
}
