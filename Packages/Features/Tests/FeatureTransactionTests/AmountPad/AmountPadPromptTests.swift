import CoreDomain
import CoreTesting
import Testing

@testable import FeatureTransaction

@Suite(.timeLimit(.minutes(1)))
struct AmountPadPromptTests {
    private let fixture: AmountPadFixture

    init() throws {
        fixture = try AmountPadFixture()
    }

    @Test("with nothing typed the prompt asks for the Amount")
    func asksForAmount() {
        #expect(fixture.makeModel().prompt == .askAmount)
    }

    @Test("with an Amount the prompt asks for the Category")
    func asksForCategory() {
        let model = fixture.makeModel()

        model.type(.five)

        #expect(model.prompt == .askCategory)
    }

    @Test("a tap on a Category with no Amount turns the prompt to attention")
    func callsAttention() async {
        let model = fixture.makeModel()
        let observing = await model.open()
        defer { observing.cancel() }

        _ = await model.save(in: fixture.food.id)

        #expect(model.prompt == .missingAmount)
    }

    @Test("attention stays with a zero typed, ends above zero, and deleting goes back to the quiet question")
    func endsAttentionAboveZero() async {
        let model = fixture.makeModel()
        let observing = await model.open()
        defer { observing.cancel() }
        _ = await model.save(in: fixture.food.id)

        model.type(.zero)
        #expect(model.prompt == .missingAmount)
        model.type(.five)
        #expect(model.prompt == .askCategory)
        model.deleteLast()
        #expect(model.prompt == .askAmount)
    }

    @Test("a save that failed says so until the next tap on a Category")
    func saysSaveFailed() async {
        let movements = InMemoryMovementRepository(writeFailure: .storageFailure)
        let model = fixture.makeModel(movements: movements)
        let observing = await model.open()
        defer { observing.cancel() }
        model.type(.five)

        _ = await model.save(in: fixture.food.id)
        #expect(model.prompt == .saveFailed)
        model.type(.zero)
        #expect(model.prompt == .saveFailed)
        movements.stopFailing()
        _ = await model.save(in: fixture.food.id)

        #expect(model.prompt == .askCategory)
    }

    @Test("after a failed save, deleting the Amount shows the quiet question")
    func quietAfterFailureWithNoAmount() async {
        let model = fixture.makeModel(movements: InMemoryMovementRepository(writeFailure: .storageFailure))
        let observing = await model.open()
        defer { observing.cancel() }
        model.type(.five)
        _ = await model.save(in: fixture.food.id)

        model.deleteLast()

        #expect(model.prompt == .askAmount)
    }
}
