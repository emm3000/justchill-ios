import CoreDomain
import CoreTesting
import Testing

@testable import FeatureTransaction

@Suite(.timeLimit(.minutes(1)))
struct EditMovementDeleteTests {
    private let fixture: EditMovementFixture

    init() throws {
        fixture = try EditMovementFixture()
    }

    @Test("a delete names the Movement as it was stored, not as the page shows it")
    func deletesStored() async throws {
        let lunch = try fixture.makeLunch()
        let movements = InMemoryMovementRepository(movements: [lunch])
        let model = fixture.makeModel(movements: movements)
        let observing = await model.open()
        defer { observing.cancel() }
        model.changeAmount(to: try Amount(cents: 2_500))
        model.pick(fixture.transport)

        let deleted = try #require(await model.delete())

        #expect(movements.stored.isEmpty)
        #expect(deleted.movement.movement == lunch)
        #expect(deleted.category == fixture.food)
    }

    @Test("its own delete, read while the page leaves, takes nothing from the page")
    func staysWhileItLeaves() async throws {
        let movements = InMemoryMovementRepository(movements: [try fixture.makeLunch()])
        let model = fixture.makeModel(movements: movements)
        let observing = await model.open()
        defer { observing.cancel() }
        model.changeAmount(to: try Amount(cents: 2_500))

        _ = await model.delete()
        // Reads arrive in order: once this one is shown, the delete was read before it.
        movements.changeElsewhere(try fixture.makeLunch(note: "Cena"))
        await model.wait { $0.noteText == "Cena" }

        #expect(model.hasChanges)
        #expect(!model.acceptsTaps)
    }

    @Test("a delete that failed says so, and keeps what was changed")
    func saysDeleteFailed() async throws {
        let movements = InMemoryMovementRepository(
            movements: [try fixture.makeLunch()], writeFailure: .storageFailure)
        let model = fixture.makeModel(movements: movements)
        let observing = await model.open()
        defer { observing.cancel() }
        model.changeAmount(to: try Amount(cents: 2_500))

        #expect(await model.delete() == nil)

        #expect(model.answer == .deleteFailed)
        #expect(model.hasChanges)
        #expect(movements.stored.count == 1)
    }
}
