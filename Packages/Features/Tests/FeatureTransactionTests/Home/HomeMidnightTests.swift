import CoreDomain
import CoreTesting
import Testing

@testable import FeatureTransaction

@Suite(.timeLimit(.minutes(1)))
struct HomeMidnightTests {
    /// When the app learns that the day changed.
    enum Moment: CaseIterable {
        case midnight, comingBack
    }

    private let fixture: HomeFixture
    /// 31 Dec 2026, 23:59 in Lima. In UTC it is already January.
    private let clock: MovableClock
    private let movements: InMemoryMovementRepository

    init() throws {
        fixture = try HomeFixture()
        clock = try MovableClock("2027-01-01T04:59:00Z")
        movements = fixture.makeRepository(
            try fixture.makeMovement(cents: 2_400, month: 12, day: 1),
            try fixture.makeMovement(cents: 900, year: 2027, month: 1, day: 1)
        )
    }

    @Test(
        "past the end of the Month Inicio shows the new one",
        arguments: Moment.allCases)
    func movesToNewMonth(moment: Moment) async throws {
        let model = fixture.makeModel(movements: movements, clock: clock)
        let reading = model.readLikeTheScreen()
        defer { reading.cancel() }
        await model.wait { $0.ledger != nil }
        #expect(try model.month == Month(year: 2026, month: 12))
        #expect(model.answer?.spend == (try Amount(cents: 2_400)))

        try clock.move(to: "2027-01-01T05:00:00Z")
        switch moment {
        case .midnight: model.updateToday()
        case .comingBack: model.comeBack()
        }
        await model.wait { $0.ledger != nil }

        #expect(try model.month == Month(year: 2027, month: 1))
        #expect(model.answer?.spend == (try Amount(cents: 900)))
    }

    @Test("the old Month leaves the screen as soon as the new one starts")
    func hidesOldMonth() async throws {
        let model = fixture.makeModel(movements: movements, clock: clock)
        let reading = Task { await model.observe() }
        defer { reading.cancel() }
        await model.wait { $0.ledger != nil }

        try clock.move(to: "2027-01-01T05:00:00Z")
        model.updateToday()

        #expect(model.phase == .loading)
    }

    @Test("a change in the old Month that arrives late is not shown under the new one")
    func ignoresLateLedger() async throws {
        let model = fixture.makeModel(movements: movements, clock: clock)
        let reading = Task { await model.observe() }
        await model.wait { $0.ledger != nil }
        try clock.move(to: "2027-01-01T05:00:00Z")
        model.updateToday()

        try await movements.add(try fixture.makeMovement(cents: 500, month: 12, day: 31))
        // The read of December has to end for the test to know that nothing more arrives.
        movements.failLedgerReads(with: .storageFailure)
        await reading.value

        #expect(model.phase == .loading)
    }

    @Test("a failure of the old Month that arrives late is not shown under the new one")
    func ignoresLateFailure() async throws {
        let model = fixture.makeModel(movements: movements, clock: clock)
        let reading = Task { await model.observe() }
        await model.wait { $0.ledger != nil }
        try clock.move(to: "2027-01-01T05:00:00Z")
        model.updateToday()

        movements.failLedgerReads(with: .storageFailure)
        await reading.value

        #expect(model.phase == .loading)
    }

    @Test("midnight inside a Month moves today and the comparison together, with no new read")
    func movesTodayInsideMonth() async throws {
        // 26 Dec 2026, 23:59 in Lima.
        let clock = try MovableClock("2026-12-27T04:59:00Z")
        let movements = fixture.makeRepository(
            try fixture.makeMovement(cents: 1_000, month: 11, day: 1),
            try fixture.makeMovement(cents: 300, month: 11, day: 27)
        )
        let model = fixture.makeModel(movements: movements, clock: clock)
        let reading = model.readLikeTheScreen()
        defer { reading.cancel() }
        await model.wait { $0.ledger != nil }
        #expect(model.answer?.sentence == .compared(.less(try Amount(cents: 1_000))))

        try clock.move(to: "2026-12-27T05:00:00Z")
        model.updateToday()

        #expect(try model.today == Day(year: 2026, month: 12, day: 27))
        #expect(model.answer?.sentence == .compared(.less(try Amount(cents: 1_300))))
    }

    @Test("a closed Month that was chosen stays over midnight", arguments: Moment.allCases)
    func keepsChosenMonth(moment: Moment) async throws {
        let november = try Month(year: 2026, month: 11)
        let model = fixture.makeModel(movements: movements, clock: clock)
        let reading = model.readLikeTheScreen()
        defer { reading.cancel() }
        model.show(november)
        await model.wait { $0.ledger?.month == november }

        try clock.move(to: "2027-01-01T05:00:00Z")
        switch moment {
        case .midnight: model.updateToday()
        case .comingBack: model.comeBack()
        }

        #expect(try model.today == Day(year: 2027, month: 1, day: 1))
        #expect(model.month == november)
        #expect(model.ledger?.month == november)
    }

    @Test("the current Month, chosen as the way back, gives way to the new one at midnight")
    func leavesCurrentMonthChosenAgain() throws {
        let model = fixture.makeModel(movements: movements, clock: clock)
        model.show(try Month(year: 2026, month: 11))
        model.show(try Month(year: 2026, month: 12))

        try clock.move(to: "2027-01-01T05:00:00Z")
        model.updateToday()

        #expect(try model.month == Month(year: 2027, month: 1))
    }

    @Test("a save just after the Month ends, before Inicio knows, still leaves it following the current Month")
    func followsCurrentMonthAfterLateSave() throws {
        let model = fixture.makeModel(movements: movements, clock: clock)
        try clock.move(to: "2027-01-01T05:00:00Z")
        model.showMonth(of: try fixture.makeMovement(cents: 900, year: 2027, month: 1, day: 1))
        model.updateToday()
        #expect(try model.month == Month(year: 2027, month: 1))

        try clock.move(to: "2027-02-01T05:00:00Z")
        model.updateToday()

        #expect(try model.month == Month(year: 2027, month: 2))
    }
}
