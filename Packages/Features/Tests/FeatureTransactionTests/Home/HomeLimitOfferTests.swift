import CoreDomain
import CoreTesting
import Testing

@testable import FeatureTransaction

/// The card of `docs/product/monthly-limit.md` as Inicio shows it. Its five conditions are tested in `CoreDomain`.
@Suite(.timeLimit(.minutes(1)))
struct HomeLimitOfferTests {
    private let fixture: HomeFixture
    private let movements: InMemoryMovementRepository

    init() throws {
        fixture = try HomeFixture()
        movements = fixture.makeRepository(try fixture.makeMovement(.income, cents: 1_000, month: 12, day: 1))
    }

    @Test("with only an Income noted, and nothing declined, the card is there")
    func offers() async {
        let model = fixture.makeModel(movements: movements)
        #expect(!model.offersLimit)
        let reading = model.readLikeTheScreen()
        defer { reading.cancel() }

        await model.wait { $0.ledger != nil }

        #expect(model.offersLimit)
    }

    @Test("the card goes in November and is back in December")
    func followsTheMonth() async throws {
        let model = fixture.makeModel(movements: movements)
        let reading = model.readLikeTheScreen()
        defer { reading.cancel() }
        let november = try Month(year: 2026, month: 11)

        model.show(november)
        await model.wait { $0.ledger?.month == november }
        #expect(!model.offersLimit)

        model.show(november.next)
        await model.wait { $0.ledger?.month == november.next }
        #expect(model.offersLimit)
    }

    @Test("\"Ahora no\" takes the card away at once")
    func declines() async {
        let model = fixture.makeModel(movements: movements)
        let reading = model.readLikeTheScreen()
        defer { reading.cancel() }
        await model.wait { $0.offersLimit }

        model.declineLimit()

        #expect(!model.offersLimit)
    }

    @Test("\"Ahora no\" still holds when the app is opened again")
    func staysDeclined() async {
        fixture.makeModel(movements: movements).declineLimit()

        let model = fixture.makeModel(movements: movements)
        let reading = model.readLikeTheScreen()
        defer { reading.cancel() }
        await model.wait { $0.ledger != nil }

        #expect(!model.offersLimit)
    }

    @Test("a Restore without limits offers it again to who never declined")
    func offersAfterARestore() async throws {
        movements.changeElsewhere([try fixture.makeLimit(cents: nil, month: 12)])
        let model = fixture.makeModel(movements: movements)
        let reading = model.readLikeTheScreen()
        defer { reading.cancel() }
        await model.wait { $0.ledger != nil }
        #expect(!model.offersLimit)

        movements.changeElsewhere([])

        await model.wait { $0.offersLimit }
    }

    @Test("a later read that fails takes the card away")
    func goesWhenOutdated() async {
        let model = fixture.makeModel(movements: movements)
        let reading = model.readLikeTheScreen()
        defer { reading.cancel() }
        await model.wait { $0.offersLimit }

        movements.failLedgerReads(with: .storageFailure)
        await model.wait { $0.isOutdated }

        #expect(!model.offersLimit)
    }
}
