import CoreDomain
import CoreTesting
import Foundation
import Testing

@testable import FeatureSettings

/// "Reemplazar todo" in `docs/product/copies.md`, "The question" and "If the ledger changed meanwhile".
@Suite(.timeLimit(.minutes(1)))
struct ReplaceTests {
    private let fixture: CopiesFixture
    private var phone: EditableLedger

    init() throws {
        phone = try CopiesFixture.phoneInUse()
        fixture = try CopiesFixture(phone: phone.ledger)
    }

    @Test("«Reemplazar todo» replaces the ledger and says what landed")
    func replaces() async {
        let model = await fixture.ask()

        let restored = await model.replace()

        #expect(restored?.text == "Volvió tu copia del 15 de diciembre, con 5 movimientos y 2 deudas")
        #expect(fixture.snapshots.stored == fixture.copy.snapshot.ledger)
        #expect(model.phase == .restored)
    }

    @Test("«Cancelar» changes nothing, and another file can be chosen")
    func cancels() async {
        let model = await fixture.ask()

        model.close()

        #expect(model.phase == .idle)
        #expect(fixture.snapshots.stored == phone.ledger)
        #expect(model.chooseFile())
    }

    @Test("an Amount changed meanwhile writes nothing, and a second tap lands")
    mutating func refusesChange() async throws {
        let model = await fixture.ask()
        try phone.changeMovement("mov-1", cents: 991)
        fixture.snapshots.changeElsewhere(phone.ledger)

        #expect(await model.replace() == nil)

        #expect(fixture.snapshots.stored == phone.ledger)
        #expect(model.question?.phone == phone.ledger)
        #expect(
            model.question?.answer?.text
                == "Algo cambió en este teléfono mientras tanto. Mira otra vez antes de reemplazar.")
        #expect(await model.replace() != nil)
        #expect(fixture.snapshots.stored == fixture.copy.snapshot.ledger)
    }

    @Test("what is only on the phone is counted again when it changed")
    mutating func countsAgain() async throws {
        let model = await fixture.ask()
        #expect(model.question?.onlyOnPhone.movements == 2)
        phone.movements.append(try CopiesFixture.movement("mov-8"))
        fixture.snapshots.changeElsewhere(phone.ledger)

        _ = await model.replace()

        #expect(model.question?.onlyOnPhone.movements == 3)
    }

    @Test("a Restore that fails keeps the question open and the ledger as it was, and says so each time")
    func fails() async {
        let model = await fixture.ask()
        fixture.snapshots.failWrites(with: .storageFailure)

        #expect(await model.replace() == nil)
        #expect(await model.replace() == nil)

        #expect(model.question?.answer?.text == "No se pudo reemplazar. Lo de este teléfono no cambió.")
        #expect(model.question?.answersGiven == 2)
        #expect(model.question?.step == .waiting)
        #expect(fixture.snapshots.stored == phone.ledger)
    }

    @Test("when the phone changed and cannot be read again, it says that nothing was replaced")
    mutating func failsToReadAgain() async throws {
        let model = await fixture.ask()
        phone.removeMovements("mov-1")
        fixture.snapshots.changeElsewhere(phone.ledger)
        fixture.snapshots.failReads(with: .storageFailure)

        #expect(await model.replace() == nil)

        #expect(model.question?.answer == .notReplaced)
        #expect(fixture.snapshots.stored == phone.ledger)
    }

    @Test("while it replaces, nothing else can be tapped, and what was said is gone")
    func blocksWhileReplacing() async {
        let model = await fixture.ask()
        fixture.snapshots.failWrites(with: .storageFailure)
        _ = await model.replace()
        fixture.snapshots.stopFailing()
        let (gate, opening) = AsyncStream.makeStream(of: Void.self)
        fixture.snapshots.holdWrites(until: gate)
        let replacing = Task { await model.replace() }
        await model.wait { $0.question?.step == .replacing }

        #expect(model.question?.answer == nil)
        #expect(await model.replace() == nil)
        #expect(await !model.saveFirst())
        model.close()
        #expect(model.question?.step == .replacing)
        #expect(fixture.files.copied.isEmpty)

        opening.finish()
        #expect(await replacing.value != nil)
    }
}
