import CoreDomain
import CoreTesting
import Testing

@testable import FeatureTransaction

@Suite(.timeLimit(.minutes(1)))
struct EditMovementSplitTests {
    private let fixture: EditMovementFixture

    init() throws {
        fixture = try EditMovementFixture()
    }

    @Test("a Spend as it is stored can be split")
    func offersSplit() async throws {
        let (model, observing) = try await open(fixture.makeLunch())
        defer { observing.cancel() }

        #expect(model.splitOffer == .ready)
        #expect(model.canSplit)
    }

    @Test("a Spend with changes has to be saved first")
    func asksToSave() async throws {
        let (model, observing) = try await open(fixture.makeLunch())
        defer { observing.cancel() }
        model.changeAmount(to: try Amount(cents: 2_500))

        #expect(model.splitOffer == .afterSaving)
        #expect(!model.canSplit)
        model.forgetChanges()
        #expect(model.canSplit)
    }

    @Test("an Income has no offer, stored or only on the page")
    func offersNothingForIncome() async throws {
        let (spend, observingSpend) = try await open(fixture.makeLunch())
        defer { observingSpend.cancel() }
        spend.pick(fixture.salary)
        #expect(spend.splitOffer == nil)

        let (income, observingIncome) = try await open(
            fixture.makeLunch(.income, categoryID: CategoryID("salary")))
        defer { observingIncome.cancel() }
        #expect(income.splitOffer == nil)
        income.pick(fixture.food)
        #expect(income.splitOffer == nil)
    }

    @Test("before it is read there is no offer")
    func offersNothingUnread() throws {
        let model = fixture.makeModel(movements: InMemoryMovementRepository(movements: [try fixture.makeLunch()]))

        #expect(model.splitOffer == nil)
        #expect(!model.canSplit)
    }

    @Test("while it deletes, the offer stays and cannot be tapped")
    func waitsForDelete() async throws {
        let (gate, opening) = AsyncStream.makeStream(of: Void.self)
        let movements = InMemoryMovementRepository(movements: [try fixture.makeLunch()], writeGate: gate)
        let model = fixture.makeModel(movements: movements)
        let observing = await model.open()
        defer { observing.cancel() }

        let deleting = Task { await model.delete() }
        await model.wait { !$0.acceptsTaps }

        #expect(model.splitOffer == .ready)
        #expect(!model.canSplit)
        opening.finish()
        _ = await deleting.value
    }

    @Test("the offer says what the document says")
    func saysOffer() {
        #expect(SplitOffer.ready.text == "Repártelo y sabrás quién te debe.")
        #expect(SplitOffer.afterSaving.text == "Guarda los cambios y podrás repartirlo.")
    }

    private func open(_ movement: Movement) async throws -> (EditMovementModel, Task<Void, Never>) {
        let model = fixture.makeModel(movements: InMemoryMovementRepository(movements: [movement]))
        return (model, await model.open())
    }
}
