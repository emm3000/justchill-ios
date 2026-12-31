import CoreDomain
import CoreTesting
import Testing

@testable import FeatureTransaction

/// The table of states in `docs/product/home.md`.
@Suite(.timeLimit(.minutes(1)))
struct HomeStatesTests {
    private let fixture: HomeFixture

    init() throws {
        fixture = try HomeFixture()
    }

    @Test("before anything is read Inicio is loading")
    func startsLoading() {
        #expect(fixture.makeModel(movements: fixture.makeRepository()).phase == .loading)
    }

    @Test("with nothing noted ever there is no answer")
    func hasNoAnswerWithNothingNoted() async {
        let model = fixture.makeModel(movements: fixture.makeRepository())
        let reading = model.readLikeTheScreen()
        defer { reading.cancel() }

        await model.wait { $0.ledger != nil }

        #expect(model.answer == nil)
    }

    @Test("a Month with data shows its answer and its days")
    func showsMonth() async throws {
        let movements = fixture.makeRepository(
            try fixture.makeMovement(cents: 1_250, month: 12, day: 1),
            try fixture.makeMovement(cents: 1_800, month: 12, day: 27)
        )
        let model = fixture.makeModel(movements: movements)
        let reading = model.readLikeTheScreen()
        defer { reading.cancel() }

        await model.wait { $0.ledger != nil }

        #expect(model.answer?.spend == (try Amount(cents: 3_050)))
        #expect(model.ledger?.listed.days.map(\.day.number) == [27, 1])
    }

    @Test("with nothing this Month the answer stays, at zero and compared")
    func keepsAnswerInEmptyMonth() async throws {
        let movements = fixture.makeRepository(try fixture.makeMovement(cents: 2_400, month: 11, day: 1))
        let model = fixture.makeModel(movements: movements)
        let reading = model.readLikeTheScreen()
        defer { reading.cancel() }

        await model.wait { $0.ledger != nil }

        #expect(model.answer?.spend == .zero)
        #expect(model.answer?.sentence == .compared(.less(try Amount(cents: 2_400))))
        #expect(model.ledger?.listed.isEmpty == true)
    }

    @Test("a Movement saved while Inicio is on screen changes the figure")
    func followsSave() async throws {
        let movements = fixture.makeRepository(try fixture.makeMovement(cents: 1_250, month: 12, day: 1))
        let model = fixture.makeModel(movements: movements)
        let reading = model.readLikeTheScreen()
        defer { reading.cancel() }
        await model.wait { $0.ledger != nil }

        try await movements.add(try fixture.makeMovement(cents: 1_800, month: 12, day: 27))
        await model.wait { $0.ledger?.listed.count == 2 }

        #expect(model.answer?.spend == (try Amount(cents: 3_050)))
    }

    @Test("a first read that fails shows no Month")
    func failsWithNothingOnScreen() async {
        let model = fixture.makeModel(movements: FailingMovementRepository(failure: .storageFailure))

        await model.observe()

        #expect(model.phase == .failed)
    }

    @Test("a later read that fails keeps the Month on screen, as outdated")
    func keepsMonthOnLaterFailure() async throws {
        let movements = fixture.makeRepository(try fixture.makeMovement(cents: 1_250, month: 12, day: 1))
        let model = fixture.makeModel(movements: movements)
        let reading = model.readLikeTheScreen()
        defer { reading.cancel() }
        await model.wait { $0.ledger != nil }

        movements.failLedgerReads(with: .storageFailure)
        await model.wait { $0.isOutdated }

        #expect(model.answer?.spend == (try Amount(cents: 1_250)))
    }
}
