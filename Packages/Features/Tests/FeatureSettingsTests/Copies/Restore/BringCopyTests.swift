import CoreDomain
import CoreTesting
import Foundation
import Testing

@testable import FeatureSettings

/// `docs/product/copies.md`, "Bringing a copy" and "When the file is refused".
@Suite(.timeLimit(.minutes(1)))
struct BringCopyTests {
    private let picked = URL(filePath: "/picked.json")

    @Test("on a new phone the example file lands without asking, and says what came back")
    func landsOnANewPhone() async throws {
        let fixture = try CopiesFixture()
        let model = fixture.makeModel()

        let restored = await model.bring(from: picked)

        #expect(restored?.text == "Volvió tu copia del 15 de diciembre, con 5 movimientos y 2 deudas")
        #expect(fixture.snapshots.stored == (try EditableLedger.example().ledger))
        #expect(model.phase == .restored)
    }

    @Test("on a phone in use it asks, and writes nothing meanwhile")
    func asksOnAPhoneInUse() async throws {
        let phone = try CopiesFixture.phoneInUse().ledger
        let fixture = try CopiesFixture(phone: phone)

        let model = await fixture.ask()

        #expect(model.question != nil)
        #expect(fixture.snapshots.stored == phone)
    }

    @Test("with a row left out of the file it asks also on a new phone")
    func asksWithARowLeftOut() async throws {
        let fixture = try CopiesFixture(leftOutCount: 1)

        let model = await fixture.ask()

        #expect(model.question != nil)
        #expect(fixture.snapshots.stored == .seeded)
    }

    @Test("a refused file says why and changes nothing", arguments: SnapshotRefusal.allCases)
    func refuses(refusal: SnapshotRefusal) async throws {
        let fixture = try CopiesFixture()
        fixture.files.answerReads(with: .failure(.snapshotRefused(refusal)))
        let model = fixture.makeModel()

        #expect(await model.bring(from: picked) == nil)

        #expect(model.phase == .refused(refusal))
        #expect(fixture.snapshots.stored == .seeded)
    }

    @Test("a file that the system does not give is one that cannot be opened")
    func fileNotGiven() throws {
        let model = try CopiesFixture().makeModel()

        model.fileNotGiven()

        #expect(model.phase == .refused(.cannotBeOpened))
    }

    @Test("after a refusal another file can be chosen")
    func choosesAnother() async throws {
        let fixture = try CopiesFixture()
        fixture.files.answerReads(with: .failure(.snapshotRefused(.empty)))
        let model = fixture.makeModel()
        _ = await model.bring(from: picked)
        fixture.files.answerReads(with: .success(fixture.copy))

        model.close()

        #expect(model.chooseFile())
        #expect(await model.bring(from: picked) != nil)
    }

    @Test("a phone that cannot be read to compare changes nothing and says so, each time")
    func failsToCompare() async throws {
        let fixture = try CopiesFixture()
        fixture.snapshots.failReads(with: .storageFailure)
        let model = fixture.makeModel()
        _ = await model.bring(from: picked)
        let first = model.answersGiven
        #expect(model.answer?.text == "No pudimos traer la copia. Lo de este teléfono no cambió.")

        _ = await model.bring(from: picked)

        #expect(model.answersGiven == first + 1)
        #expect(model.phase == .idle)
        #expect(fixture.snapshots.stored == .seeded)
    }

    @Test("what failed goes away with the next tap")
    func forgetsFailure() async throws {
        let fixture = try CopiesFixture()
        fixture.snapshots.failReads(with: .storageFailure)
        let model = fixture.makeModel()
        _ = await model.bring(from: picked)

        #expect(model.chooseFile())

        #expect(model.answer == nil)
    }

    @Test("a Restore without asking that fails changes nothing and says so")
    func failsToLand() async throws {
        let fixture = try CopiesFixture()
        fixture.snapshots.failWrites(with: .storageFailure)
        let model = fixture.makeModel()

        #expect(await model.bring(from: picked) == nil)

        #expect(model.answer == .notBrought)
        #expect(model.phase == .idle)
        #expect(fixture.snapshots.stored == .seeded)
    }

    @Test("a phone that changes before it lands without asking opens the question, with no text")
    func asksWhenItChanged() async throws {
        let fixture = try CopiesFixture()
        let (gate, opening) = AsyncStream.makeStream(of: Void.self)
        fixture.snapshots.holdWrites(until: gate)
        let model = fixture.makeModel()
        let bringing = Task { await model.bring(from: picked) }
        await model.wait { $0.phase == .landing }
        var changed = EditableLedger(.seeded)
        changed.movements = [try CopiesFixture.movement("lunch")]
        fixture.snapshots.changeElsewhere(changed.ledger)
        opening.finish()

        #expect(await bringing.value == nil)

        #expect(model.question?.phone == changed.ledger)
        #expect(model.question?.answer == nil)
        #expect(fixture.snapshots.stored == changed.ledger)
    }

    @Test("while a file is read no other can be chosen")
    func readsOneAtATime() async throws {
        let fixture = try CopiesFixture(phone: try CopiesFixture.phoneInUse().ledger)
        let (gate, opening) = AsyncStream.makeStream(of: Void.self)
        fixture.files.holdReading(until: gate)
        let model = fixture.makeModel()
        let bringing = Task { await model.bring(from: picked) }
        await model.wait { $0.phase == .reading }

        #expect(!model.chooseFile())
        #expect(await model.bring(from: picked) == nil)
        #expect(model.secondLine == "Trayendo tu copia…")

        opening.finish()
        _ = await bringing.value
        #expect(model.secondLine == "El que guardaste antes")
        #expect(model.question != nil)
    }

    @Test("leaving the page while the file is read writes nothing")
    func leavesWhileReading() async throws {
        let fixture = try CopiesFixture()
        let (gate, opening) = AsyncStream.makeStream(of: Void.self)
        fixture.files.holdReading(until: gate)
        let model = fixture.makeModel()
        let bringing = Task { await model.bring(from: picked) }
        await model.wait { $0.phase == .reading }

        model.pageLeft()
        opening.finish()

        #expect(await bringing.value == nil)
        #expect(model.phase == .idle)
        #expect(fixture.snapshots.stored == .seeded)
    }

    @Test("leaving the page while the phone is compared writes nothing")
    func leavesWhileComparing() async throws {
        let fixture = try CopiesFixture()
        let (gate, opening) = AsyncStream.makeStream(of: Void.self)
        fixture.snapshots.holdReads(until: gate)
        let model = fixture.makeModel()
        let bringing = Task { await model.bring(from: picked) }
        await fixture.snapshots.waitForRead()

        model.pageLeft()
        opening.finish()

        #expect(await bringing.value == nil)
        #expect(fixture.snapshots.stored == .seeded)
    }

    @Test("the answer of a file given up never replaces the one picked after it")
    func ignoresLateAnswer() async throws {
        let fixture = try CopiesFixture(phone: try CopiesFixture.phoneInUse().ledger)
        let (gate, opening) = AsyncStream.makeStream(of: Void.self)
        fixture.files.holdReading(until: gate)
        fixture.files.answerReads(with: .failure(.snapshotRefused(.damaged)))
        let model = fixture.makeModel()
        let late = Task { await model.bring(from: picked) }
        await model.wait { $0.phase == .reading }
        model.pageLeft()
        fixture.files.answerReads(with: .success(fixture.copy))
        fixture.files.holdReading(until: nil)
        _ = await model.bring(from: picked)

        opening.finish()
        _ = await late.value

        #expect(model.question != nil)
    }

    @Test("a Restore that has begun finishes though the page is left, and is told")
    func finishesOnceBegun() async throws {
        let fixture = try CopiesFixture()
        let (gate, opening) = AsyncStream.makeStream(of: Void.self)
        fixture.snapshots.holdWrites(until: gate)
        let model = fixture.makeModel()
        let bringing = Task { await model.bring(from: picked) }
        await model.wait { $0.phase == .landing }

        model.pageLeft()
        #expect(!model.chooseFile())
        opening.finish()

        #expect(await bringing.value != nil)
        #expect(fixture.snapshots.stored == fixture.copy.snapshot.ledger)
    }

    @Test("the page opened again while a Restore goes on takes no second file")
    func waitsForTheFirstFile() async throws {
        let fixture = try CopiesFixture()
        let (gate, opening) = AsyncStream.makeStream(of: Void.self)
        fixture.snapshots.holdWrites(until: gate)
        let model = fixture.makeModel()
        let bringing = Task { await model.bring(from: picked) }
        await model.wait { $0.phase == .landing }
        model.pageLeft()

        model.pageOpened()

        #expect(model.secondLine == "Trayendo tu copia…")
        #expect(!model.chooseFile())
        #expect(await model.bring(from: picked) == nil)
        opening.finish()
        #expect(await bringing.value != nil)
    }

    @Test("after a Restore the page takes another file the next time it opens")
    func opensAgainAfterRestore() async throws {
        let fixture = try CopiesFixture()
        let model = fixture.makeModel()
        _ = await model.bring(from: picked)
        #expect(!model.chooseFile())
        model.pageLeft()

        model.pageOpened()

        #expect(model.chooseFile())
    }

    @Test("a Restore that does not land once the page was left says nothing", arguments: [true, false])
    func saysNothingWhenLeft(hasChanged: Bool) async throws {
        let fixture = try CopiesFixture()
        let (gate, opening) = AsyncStream.makeStream(of: Void.self)
        fixture.snapshots.holdWrites(until: gate)
        let model = fixture.makeModel()
        let bringing = Task { await model.bring(from: picked) }
        await model.wait { $0.phase == .landing }
        model.pageLeft()
        if hasChanged {
            var changed = EditableLedger(.seeded)
            changed.movements = [try CopiesFixture.movement("lunch")]
            fixture.snapshots.changeElsewhere(changed.ledger)
        } else {
            fixture.snapshots.failWrites(with: .storageFailure)
        }
        opening.finish()

        #expect(await bringing.value == nil)
        model.pageOpened()
        #expect(model.phase == .idle)
        #expect(model.answer == nil)
    }

    @Test("a Restore that fails with the page open again says so")
    func saysFailureWhenBack() async throws {
        let fixture = try CopiesFixture()
        let (gate, opening) = AsyncStream.makeStream(of: Void.self)
        fixture.snapshots.holdWrites(until: gate)
        let model = fixture.makeModel()
        let bringing = Task { await model.bring(from: picked) }
        await model.wait { $0.phase == .landing }
        model.pageLeft()
        model.pageOpened()
        fixture.snapshots.failWrites(with: .storageFailure)
        opening.finish()

        #expect(await bringing.value == nil)
        #expect(model.answer == .notBrought)
    }

    @Test("while a copy is being saved no file can be chosen")
    func waitsForACopy() async throws {
        let fixture = try CopiesFixture()
        let exports = fixture.makeExports()
        let model = fixture.makeModel(exports: exports)
        let saving = Task { await exports.saveCopy() }
        await exports.wait { $0.fileToPlace != nil }

        #expect(!model.chooseFile())
        #expect(model.answer?.text == "Espera a que termine la operación en curso.")
        #expect(await model.bring(from: picked) == nil)
        #expect(fixture.snapshots.stored == .seeded)

        exports.placed(.cancelled)
        _ = await saving.value
    }
}
