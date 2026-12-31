import CoreDomain
import CoreTesting
import Testing

@testable import FeatureTransaction

/// What the pad of `docs/product/monthly-limit.md` shows when it opens: the Amount, the hint, the note and the states.
@Suite(.timeLimit(.minutes(1)))
struct LimitPadOpeningTests {
    private let fixture: LimitPadFixture

    init() throws {
        fixture = try LimitPadFixture()
    }

    @Test(
        "it opens with the whole soles of the limit, or with nothing when they cannot be typed",
        arguments: [(180_000, "1,800"), (180_050, "1,800"), (0, ""), (99, ""), (1_000_000_000, "")]
            as [(Int64, String)])
    func opensWithTheLimit(cents: Int64, typed: String) async throws {
        let model = try await fixture.makeOpenModel(limitCents: cents)

        #expect(model.typedAmount.shown == typed)
        #expect(model.contents?.otherAction == "Quitar el límite")
    }

    @Test("with no limit it opens with nothing typed, and lets go on without one")
    func opensEmpty() async throws {
        let model = try await fixture.makeOpenModel()

        #expect(model.typedAmount.shown.isEmpty)
        #expect(model.contents?.otherAction == "Seguir sin límite")
        #expect(model.noteText == "No bloquea nada ni te manda avisos.")
    }

    @Test("a limit that was removed is no limit")
    func opensAfterARemoval() async throws {
        let movements = fixture.home.makeRepository(limitChanges: [
            try fixture.home.makeLimit(cents: 180_000, month: 11), try fixture.home.makeLimit(cents: nil, month: 12),
        ])
        let model = fixture.makeModel(movements: movements)
        let reading = model.readLikeTheScreen()
        defer { reading.cancel() }

        await model.wait { $0.contents != nil }

        #expect(model.contents?.hasLimit == false)
        #expect(model.typedAmount.shown.isEmpty)
    }

    @Test("with a limit the note says since when it holds")
    func saysSinceWhen() async throws {
        let model = try await fixture.makeOpenModel(limitCents: 180_000)

        #expect(model.noteText == "Vale desde diciembre. Los meses de antes no cambian.")
    }

    @Test("the hint says what was spent in the Month before, with or without a limit", arguments: [180_000, nil])
    func hintsTheMonthBefore(limitCents: Int64?) async throws {
        let movements = fixture.home.makeRepository(
            try fixture.home.makeMovement(cents: 130_000, month: 11, day: 27),
            try fixture.home.makeMovement(cents: 29_000, month: 11, day: 28),
            limitChanges: try limitCents.map { [try fixture.home.makeLimit(cents: $0, month: 11)] } ?? [])

        #expect(try await hint(movements) == "En noviembre gastaste S/\u{00A0}1,590.00.")
    }

    @Test("with only Incomes in the Month before, the hint is to go on without a limit")
    func hintsToGoOn() async throws {
        let movements = fixture.home.makeRepository(
            try fixture.home.makeMovement(.income, cents: 320_000, month: 11, day: 1))

        #expect(
            try await hint(movements) == "Si no sabes cuánto, sigue sin límite: el próximo mes ya verás cuánto gastas.")
    }

    @Test("with a limit and nothing spent in the Month before there is no hint")
    func hasNoHint() async throws {
        #expect(try await fixture.makeOpenModel(limitCents: 180_000).contents?.hint == nil)
    }

    @Test("before it is read there is no pad")
    func startsLoading() {
        #expect(fixture.makeModel(movements: fixture.home.makeRepository()).phase == .loading)
    }

    @Test("each first read that fails is counted, so that it is said again, and trying again goes back to loading")
    func failsToRead() async {
        let model = fixture.makeModel(movements: FailingMovementRepository(failure: .storageFailure))

        await model.observe()
        #expect(model.phase == .failed)
        #expect(model.failedReads == 1)

        model.readAgain()
        #expect(model.phase == .loading)

        await model.observe()
        #expect(model.failedReads == 2)
    }

    @Test("trying again asks the screen for another read, which opens with the limit")
    func readsAgain() async throws {
        let movements = fixture.home.makeRepository(
            limitChanges: [try fixture.home.makeLimit(cents: 180_000, month: 11)], ledgerFailure: .storageFailure)
        let model = fixture.makeModel(movements: movements)
        let reading = model.readLikeTheScreen()
        defer { reading.cancel() }
        await model.wait { $0.phase == .failed }

        movements.stopFailing()
        model.readAgain()
        await model.wait { $0.contents != nil }

        #expect(model.typedAmount.shown == "1,800")
    }

    @Test("a later read that fails leaves the pad as it was and says nothing")
    func keepsThePad() async throws {
        let movements = fixture.home.makeRepository(limitChanges: [
            try fixture.home.makeLimit(cents: 180_000, month: 11)
        ])
        let model = fixture.makeModel(movements: movements)
        let reading = Task { await model.observe() }
        await model.wait { $0.contents != nil }

        movements.failLedgerReads(with: .storageFailure)
        await reading.value

        #expect(model.contents?.hasLimit == true)
        #expect(model.failedReads == 0)
    }

    @Test("a change elsewhere leaves what is typed alone")
    func keepsWhatIsTyped() async throws {
        let movements = fixture.home.makeRepository()
        let model = fixture.makeModel(movements: movements)
        let reading = model.readLikeTheScreen()
        defer { reading.cancel() }
        await model.wait { $0.contents != nil }
        model.type("25")

        movements.changeElsewhere([try fixture.home.makeLimit(cents: 180_000, month: 11)])
        await model.wait { $0.contents?.hasLimit == true }

        #expect(model.typedAmount.shown == "25")
    }

    private func hint(_ movements: InMemoryMovementRepository) async throws -> String? {
        let model = fixture.makeModel(movements: movements)
        let reading = model.readLikeTheScreen()
        defer { reading.cancel() }
        await model.wait { $0.contents != nil }
        return model.contents?.hint
    }
}
