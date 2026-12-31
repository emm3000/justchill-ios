import CoreDomain
import CoreTesting
import Testing

@testable import FeatureTransaction

/// Setting, changing and removing the limit. `docs/product/monthly-limit.md`, "The pad".
@Suite(.timeLimit(.minutes(1)))
struct LimitPadWritingTests {
    private let fixture: LimitPadFixture

    init() throws {
        fixture = try LimitPadFixture()
    }

    @Test("what is typed becomes the limit", arguments: [("1", 100), ("2500", 250_000), ("9999999", 999_999_900)])
    func saves(typed: String, cents: Int64) async throws {
        let limits = fixture.makeLimits()
        let model = try await fixture.makeOpenModel(limits: limits)
        model.type(typed)

        #expect(await model.save())

        #expect(limits.writes == [try fixture.home.makeLimit(cents: cents, month: 12)])
    }

    @Test("an eighth digit changes nothing")
    func stopsAtSevenDigits() async throws {
        let model = try await fixture.makeOpenModel()

        model.type("99999991")

        #expect(model.typedAmount.shown == "9,999,999")
    }

    @Test("a digit goes after the limit that was there, delete takes the last one and holding it all of them")
    func typesAfterTheLimit() async throws {
        let model = try await fixture.makeOpenModel(limitCents: 180_000)

        model.type("5")
        #expect(model.typedAmount.shown == "18,005")
        model.press(.delete)
        #expect(model.typedAmount.shown == "1,800")
        model.clear()
        #expect(model.typedAmount.shown.isEmpty)
    }

    @Test(
        "with nothing typed it is refused, and nothing is written",
        arguments: [
            (nil, "El límite empieza en S/\u{00A0}1. Si no quieres uno, sigue sin límite."),
            (180_000, "El límite empieza en S/\u{00A0}1. Si ya no quieres uno, quítalo."),
        ] as [(Int64?, String)])
    func refusesNothing(limitCents: Int64?, text: String) async throws {
        let limits = fixture.makeLimits()
        let model = try await fixture.makeOpenModel(limitCents: limitCents, limits: limits)
        model.clear()

        #expect(await !model.save())

        #expect(model.noteText == text)
        #expect(limits.writes.isEmpty)
    }

    @Test("a refusal outlives a zero, and goes with the first digit above it")
    func keepsTheRefusal() async throws {
        let model = try await fixture.makeOpenModel()
        _ = await model.save()

        model.type("0")
        #expect(model.note == .missingAmount)
        model.type("5")

        #expect(model.note == .quiet)
    }

    @Test("each refusal is counted, so that the same one is said again")
    func countsRefusals() async throws {
        let model = try await fixture.makeOpenModel()

        _ = await model.save()
        _ = await model.save()

        #expect(model.failedTries == 2)
    }

    @Test("a save that fails says so, each time, and keeps what was typed")
    func saysItWasNotSaved() async throws {
        let model = try await fixture.makeOpenModel(limits: fixture.makeLimits(writeFailure: .storageFailure))
        model.type("2500")

        #expect(await !model.save())
        #expect(await !model.save())

        #expect(model.noteText == "No se guardó. Prueba otra vez.")
        #expect(model.failedTries == 2)
        #expect(model.typedAmount.shown == "2,500")
        #expect(model.acceptsTaps)
    }

    @Test("removing writes no Amount in the current Month, whatever is typed")
    func removes() async throws {
        let limits = fixture.makeLimits()
        let model = try await fixture.makeOpenModel(limitCents: 180_000, limits: limits)
        model.type("5")

        #expect(await model.remove())

        #expect(limits.writes == [try fixture.home.makeLimit(cents: nil, month: 12)])
    }

    @Test("a removal that fails says so")
    func saysItWasNotRemoved() async throws {
        let model = try await fixture.makeOpenModel(
            limitCents: 180_000, limits: fixture.makeLimits(writeFailure: .storageFailure))

        #expect(await !model.remove())

        #expect(model.noteText == "No se quitó. Prueba otra vez.")
        #expect(model.failedTries == 1)
    }

    @Test("a limit of zero, which only a Restore brings, can be removed")
    func removesZero() async throws {
        let limits = fixture.makeLimits()
        let model = try await fixture.makeOpenModel(limitCents: 0, limits: limits)

        #expect(await model.remove())

        #expect(limits.writes.count == 1)
    }

    enum SecondTap: CaseIterable {
        case save, remove
    }

    @Test("a second tap while it saves writes nothing", arguments: SecondTap.allCases)
    func savesOnce(second: SecondTap) async throws {
        let (gate, opening) = AsyncStream.makeStream(of: Void.self)
        let limits = fixture.makeLimits(writeGate: gate)
        let model = try await fixture.makeOpenModel(limitCents: 180_000, limits: limits)
        model.type("5")
        let first = Task { await model.save() }
        await model.wait { !$0.acceptsTaps }

        #expect(await !tap(second, on: model))
        opening.finish()

        #expect(await first.value)
        #expect(limits.writes == [try fixture.home.makeLimit(cents: 1_800_500, month: 12)])
    }

    @Test("a second tap while it removes writes nothing", arguments: SecondTap.allCases)
    func removesOnce(second: SecondTap) async throws {
        let (gate, opening) = AsyncStream.makeStream(of: Void.self)
        let limits = fixture.makeLimits(writeGate: gate)
        let model = try await fixture.makeOpenModel(limitCents: 180_000, limits: limits)
        let first = Task { await model.remove() }
        await model.wait { !$0.acceptsTaps }

        #expect(await !tap(second, on: model))
        opening.finish()

        #expect(await first.value)
        #expect(limits.writes == [try fixture.home.makeLimit(cents: nil, month: 12)])
    }

    @Test("after it saved nothing else is written while the pad leaves", arguments: SecondTap.allCases)
    func staysDone(second: SecondTap) async throws {
        let limits = fixture.makeLimits()
        let model = try await fixture.makeOpenModel(limitCents: 180_000, limits: limits)
        _ = await model.save()

        #expect(await !tap(second, on: model))

        #expect(limits.writes.count == 1)
    }

    @Test("a key pressed while it saves changes nothing")
    func ignoresKeysWhileSaving() async throws {
        let (gate, opening) = AsyncStream.makeStream(of: Void.self)
        let model = try await fixture.makeOpenModel(limits: fixture.makeLimits(writeGate: gate))
        model.type("25")
        let save = Task { await model.save() }
        await model.wait { !$0.acceptsTaps }

        model.type("5")
        model.clear()
        opening.finish()
        _ = await save.value

        #expect(model.typedAmount.shown == "25")
    }

    @Test("trying again after a failure goes back to the quiet note while it saves")
    func isQuietWhileSavingAgain() async throws {
        let (gate, opening) = AsyncStream.makeStream(of: Void.self)
        let limits = fixture.makeLimits(writeGate: gate)
        let model = try await fixture.makeOpenModel(limitCents: 180_000, limits: limits)
        model.clear()
        _ = await model.save()
        #expect(model.note == .missingAmount)
        let retry = Task { await model.remove() }
        await model.wait { !$0.acceptsTaps }

        #expect(model.note == .quiet)
        opening.finish()
        _ = await retry.value
    }

    @Test("its own write does not change the words of the pad while it saves")
    func keepsItsWords() async throws {
        let movements = fixture.home.makeRepository()
        let (gate, opening) = AsyncStream.makeStream(of: Void.self)
        let model = fixture.makeModel(movements: movements, limits: fixture.makeLimits(writeGate: gate))
        let reading = Task { await model.observe() }
        await model.wait { $0.contents != nil }
        model.type("25")
        let save = Task { await model.save() }
        await model.wait { !$0.acceptsTaps }

        movements.changeElsewhere([try fixture.home.makeLimit(cents: 2_500, month: 12)])
        // The read has to end for the test to know that the change arrived.
        movements.failLedgerReads(with: .storageFailure)
        await reading.value

        #expect(model.contents?.otherAction == "Seguir sin límite")
        opening.finish()
        _ = await save.value
        #expect(model.contents?.otherAction == "Seguir sin límite")
    }

    private func tap(_ tap: SecondTap, on model: LimitPadModel) async -> Bool {
        switch tap {
        case .save: await model.save()
        case .remove: await model.remove()
        }
    }
}
