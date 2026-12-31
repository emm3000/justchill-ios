import CoreDomain
import CoreTesting
import Testing

@testable import FeatureTransaction

/// "Midnight" in `docs/product/monthly-limit.md`: the Month changes with the pad open.
@Suite(.timeLimit(.minutes(1)))
struct LimitPadMidnightTests {
    private let fixture: LimitPadFixture
    /// 31 Dec 2026, 23:59 in Lima.
    private let clock: MovableClock
    private let movements: InMemoryMovementRepository

    init() throws {
        fixture = try LimitPadFixture()
        clock = try MovableClock("2027-01-01T04:59:00Z")
        movements = fixture.home.makeRepository(
            try fixture.home.makeMovement(cents: 115_750, month: 12, day: 1),
            limitChanges: [try fixture.home.makeLimit(cents: 180_000, month: 11)])
    }

    @Test("the hint and the note take the new Month, and what was typed stays")
    func followsTheMonth() async throws {
        let model = fixture.makeModel(movements: movements, clock: clock)
        let reading = model.readLikeTheScreen()
        defer { reading.cancel() }
        await model.wait { $0.contents != nil }
        model.type("5")
        #expect(model.contents?.hint == nil)

        try clock.move(to: "2027-01-01T05:00:00Z")
        model.dayChanged()
        await model.wait { $0.contents?.month.number == 1 }

        #expect(model.typedAmount.shown == "18,005")
        #expect(model.contents?.hint == "En diciembre gastaste S/\u{00A0}1,157.50.")
        #expect(model.noteText == "Vale desde enero. Los meses de antes no cambian.")
    }

    @Test("when the first read failed, the read of the new Month opens with the limit there is")
    func opensAfterAFailedRead() async throws {
        movements.failNextLedgerReads(with: .storageFailure)
        let model = fixture.makeModel(movements: movements, clock: clock)
        let reading = model.readLikeTheScreen()
        defer { reading.cancel() }
        await model.wait { $0.phase == .failed }

        movements.stopFailing()
        try clock.move(to: "2027-01-01T05:00:00Z")
        model.dayChanged()
        await model.wait { $0.contents != nil }

        #expect(model.typedAmount.shown == "1,800")
    }

    @Test("the limit is written in the Month of the tap, also before the pad knows that it changed")
    func writesInTheMonthOfTheTap() async throws {
        let limits = fixture.makeLimits(clock: clock)
        let model = fixture.makeModel(movements: movements, limits: limits, clock: clock)
        let reading = model.readLikeTheScreen()
        defer { reading.cancel() }
        await model.wait { $0.contents != nil }

        try clock.move(to: "2027-01-01T05:00:00Z")
        _ = await model.save()

        #expect(limits.writes == [try fixture.home.makeLimit(cents: 180_000, year: 2027, month: 1)])
    }

    @Test("a change in the old Month that arrives late is not shown in the new one")
    func ignoresLateLedger() async throws {
        let model = fixture.makeModel(movements: movements, clock: clock)
        let reading = Task { await model.observe() }
        await model.wait { $0.contents != nil }
        try clock.move(to: "2027-01-01T05:00:00Z")
        model.dayChanged()

        movements.changeElsewhere([])
        // The read of December has to end for the test to know that nothing more arrives.
        movements.failLedgerReads(with: .storageFailure)
        await reading.value

        #expect(model.contents?.hasLimit == true)
    }
}
