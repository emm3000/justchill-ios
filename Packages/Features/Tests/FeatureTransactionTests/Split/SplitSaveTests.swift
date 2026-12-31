import CoreDomain
import CoreTesting
import Testing

@testable import FeatureTransaction

@Suite(.timeLimit(.minutes(1)))
struct SplitSaveTests {
    private let fixture: SplitFixture
    private let lunch: Movement

    init() throws {
        fixture = try SplitFixture()
        lunch = try fixture.makeLunch()
    }

    @Test("it writes what was on the page")
    func saves() async throws {
        let movements = InMemoryMovementRepository(movements: [lunch])
        let (model, observing) = try await open(movements)
        defer { observing.cancel() }
        model.add("Luis")
        try model.changeShare(of: "Luis", cents: 1_000)

        let split = await model.save()

        #expect(split?.owed.cents == 1_000)
        #expect(movements.stored.map(\.amount.cents) == [7_000])
        #expect(movements.splitLoans.map(\.principal.cents) == [1_000])
        #expect(!model.acceptsTaps)
    }

    @Test("while it saves, a second tap and any change do nothing, and the page stays as it was after it")
    func savesOnce() async throws {
        let (gate, opening) = AsyncStream.makeStream(of: Void.self)
        let movements = InMemoryMovementRepository(movements: [lunch], writeGate: gate)
        let (model, observing) = try await open(movements)
        defer { observing.cancel() }
        model.add("Ana Torres")
        let shown = model.contents

        let firstTap = Task { await model.save() }
        await model.wait { !$0.acceptsTaps }
        let secondSave = await model.save()
        model.add("Beto")
        model.remove(PersonKey("Ana Torres"))
        opening.finish()

        #expect(await firstTap.value != nil)
        #expect(secondSave == nil)
        #expect(movements.splitLoans.count == 1)
        var reads = movements.movement(lunch.id).makeAsyncIterator()
        _ = try await reads.next(isolation: #isolation)
        #expect(model.contents == shown)
        #expect(model.line != .spendChanged)
    }

    @Test("a save that failed says so beside what can be done, until something changes")
    func saysFailure() async throws {
        let movements = InMemoryMovementRepository(movements: [lunch], writeFailure: .storageFailure)
        let (model, observing) = try await open(movements)
        defer { observing.cancel() }
        model.add("Ana Torres")

        #expect(await model.save() == nil)
        #expect(model.answer.hasSaveFailed)
        #expect(model.split != nil)
        model.changeName(to: "B")

        #expect(!model.answer.hasSaveFailed)
        #expect(model.names == ["Ana Torres"])
    }

    @Test("two saves that fail are two answers")
    func countsFailures() async throws {
        let movements = InMemoryMovementRepository(movements: [lunch], writeFailure: .storageFailure)
        let (model, observing) = try await open(movements)
        defer { observing.cancel() }
        model.add("Ana Torres")
        _ = await model.save()
        let first = model.answer

        _ = await model.save()

        #expect(model.answer != first)
    }

    @Test("a save tried again after a failure writes once")
    func savesAgain() async throws {
        let movements = InMemoryMovementRepository(movements: [lunch], writeFailure: .storageFailure)
        let (model, observing) = try await open(movements)
        defer { observing.cancel() }
        model.add("Ana Torres")
        _ = await model.save()
        movements.stopFailing()

        #expect(await model.save() != nil)
        #expect(movements.splitLoans.count == 1)
    }

    @Test("a save that finds the Spend deleted closes the page, before any read says so")
    func isGone() async throws {
        let movements = InMemoryMovementRepository(movements: [lunch], writeFailure: .movementNotFound)
        let (model, observing) = try await open(movements)
        defer { observing.cancel() }
        model.add("Ana Torres")

        #expect(await model.save() == nil)
        #expect(model.phase == .gone)
        #expect(!model.answer.hasSaveFailed)
    }

    @Test("a save that finds the Spend changed says so, before any read brings the change")
    func saysChange() async throws {
        let movements = InMemoryMovementRepository(movements: [lunch], writeFailure: .changedSinceShown)
        let (model, observing) = try await open(movements)
        defer { observing.cancel() }
        model.add("Ana Torres")

        #expect(await model.save() == nil)
        #expect(model.line == .spendChanged)
        #expect(!model.answer.hasSaveFailed)
    }

    @Test("a date after today is refused until the Split is touched, and typing a name is not touching it")
    func refusesDate() async throws {
        let clock = try FixedClock("2026-12-19T20:00:00Z")
        let movements = InMemoryMovementRepository(movements: [lunch])
        let (model, observing) = try await open(movements, clock: clock)
        defer { observing.cancel() }
        model.add("Ana Torres")
        try #require(model.split != nil)

        #expect(await model.save() == nil)
        #expect(model.line == .dateAfterToday)
        model.changeName(to: "B")
        #expect(model.line == .dateAfterToday)
        model.changeName(to: "")
        model.reviewShares()

        #expect(model.split != nil)
        #expect(movements.splitLoans.isEmpty)
    }

    private func open(
        _ movements: InMemoryMovementRepository, clock: FixedClock? = nil
    ) async throws -> (SplitModel, Task<Void, Never>) {
        let model = try fixture.makeModel(movements: movements, clock: clock)
        return (model, await model.open())
    }
}
