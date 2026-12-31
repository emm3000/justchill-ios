import CoreDomain
import CoreTesting
import Foundation
import Testing

@testable import FeatureSettings

/// `docs/product/copies.md`, "Saving the full copy" and the second line of "Guardar en un archivo".
@Suite(.timeLimit(.minutes(1)))
struct SaveCopyTests {
    private let fixture: CopiesFixture
    private let model: ExportModel
    private let phone: EditableLedger

    init() throws {
        phone = try CopiesFixture.phoneInUse()
        fixture = try CopiesFixture(phone: phone.ledger)
        model = fixture.makeExports()
    }

    @Test("with no copy saved ever, the row says so")
    func startsWithNone() {
        #expect(model.secondLine == "No tenemos registro de uno")
    }

    @Test("a saved copy is told, and the row counts from today")
    func saves() async {
        let isSaved = await saveCopy(.saved)

        #expect(isSaved)
        #expect(model.answer(on: .settings) == nil)
        #expect(model.secondLine == "La última vez, hoy")
    }

    @Test(
        "the row counts days of the calendar in the phone's time zone, never below zero",
        arguments: [
            // Fifteen minutes later it is another day in Lima.
            ("2026-12-29T05:00:00Z", "La última vez, ayer"),
            ("2026-12-31T18:45:00Z", "La última vez, hace 3 días"),
            ("2026-12-20T18:45:00Z", "La última vez, hoy"),
        ])
    func countsDays(later: String, line: String) async throws {
        try fixture.clock.move(to: "2026-12-29T04:45:00Z")
        _ = await saveCopy(.saved)

        try fixture.clock.move(to: later)
        model.refreshDay()

        #expect(model.secondLine == line)
    }

    @Test("the date of the last copy is still there when the app opens again")
    func keepsDate() async {
        _ = await saveCopy(.saved)

        #expect(fixture.makeExports().secondLine == "La última vez, hoy")
    }

    @Test("the file holds the ledger of the tap, with its name and its time")
    func holdsLedgerOfTheTap() async throws {
        let saving = Task { await model.saveCopy() }
        await model.wait { $0.fileToPlace != nil }
        fixture.snapshots.changeElsewhere(.seeded)
        #expect(model.fileToPlace?.name == "copy-12-28.json")
        model.placed(.saved)
        _ = await saving.value

        #expect(
            fixture.files.copied
                == [Snapshot(ledger: phone.ledger, exportedAt: fixture.clock.now, appVersion: "1.0.0")])
    }

    @Test("closing the dialog says nothing and does not count as a copy")
    func cancels() async {
        let isSaved = await saveCopy(.cancelled)

        #expect(!isSaved)
        #expect(model.answer(on: .settings) == nil)
        #expect(model.secondLine == "No tenemos registro de uno")
    }

    @Test("a copy that could not be saved says so and does not count")
    func fails() async {
        let isSaved = await saveCopy(.failed)

        #expect(!isSaved)
        #expect(model.answer(on: .settings)?.text == "No pudimos guardar tu copia. Prueba otra vez.")
        #expect(model.secondLine == "No tenemos registro de uno")
    }

    @Test("the same failure again is another answer, and has to be read aloud")
    func failsTwice() async {
        _ = await saveCopy(.failed)
        let first = model.answersGiven

        _ = await saveCopy(.failed)

        #expect(model.answer(on: .settings) == .copyNotSaved)
        #expect(model.answersGiven == first + 1)
    }

    @Test("a ledger that cannot be read makes no file")
    func failsToRead() async {
        fixture.snapshots.failReads(with: .storageFailure)

        #expect(await !model.saveCopy())

        #expect(model.answer(on: .settings)?.text == "No pudimos leer tu data")
        #expect(model.phase == .idle)
        #expect(fixture.files.copied.isEmpty)
    }

    @Test("while a file is being made the row says so, and nothing else can open")
    func makesOneAtATime() async {
        let (gate, opening) = AsyncStream.makeStream(of: Void.self)
        fixture.files.holdMaking(until: gate)
        let saving = Task { await model.saveCopy() }
        await model.wait { $0.isMaking }

        #expect(model.secondLine == "Preparando…")
        #expect(!model.allowOpening(on: .settings))
        #expect(model.answer(on: .settings)?.text == "Espera a que termine la operación en curso.")
        #expect(await !model.saveCopy())
        #expect(model.isMaking)

        opening.finish()
        await model.wait { $0.fileToPlace != nil }
        #expect(model.answer(on: .settings) == nil)
        model.placed(.cancelled)
        _ = await saving.value
        #expect(fixture.files.copied.count == 1)
        #expect(model.allowOpening(on: .settings))
    }

    @Test("while its place is being chosen no other file can start")
    func waitsForPlace() async {
        let saving = Task { await model.saveCopy() }
        await model.wait { $0.fileToPlace != nil }

        #expect(!model.acceptsTaps)
        #expect(model.secondLine == "No tenemos registro de uno")
        await model.shareTable()
        #expect(model.answer(on: .settings) == .busy)
        #expect(model.fileToPlace != nil)

        model.placed(.saved)
        #expect(await saving.value)
    }

    @Test("when Ajustes was left the dialog does not open, and the failure waits there")
    func waitsForReturn() async {
        let (gate, opening) = AsyncStream.makeStream(of: Void.self)
        fixture.files.holdMaking(until: gate)
        let saving = Task { await model.saveCopy() }
        await model.wait { $0.isMaking }

        model.pageLeft(.settings)
        #expect(model.secondLine == "Preparando…")
        opening.finish()

        #expect(await !saving.value)
        #expect(model.phase == .idle)
        #expect(model.answer(on: .settings)?.text == "No pudimos guardar tu copia. Prueba otra vez.")
    }

    @Test("a dialog that never opened because the page left does not block the next copy")
    func leavesWhilePlacing() async {
        let saving = Task { await model.saveCopy() }
        await model.wait { $0.fileToPlace != nil }

        model.pageLeft(.settings)

        #expect(await !saving.value)
        #expect(model.answer(on: .settings) == .copyNotSaved)
        #expect(model.acceptsTaps)
    }

    @Test("leaving Traer una copia gives up nothing that Ajustes asked for, nor what it said")
    func keepsWhatOthersLeave() async {
        let saving = Task { await model.saveCopy() }
        await model.wait { $0.fileToPlace != nil }

        model.pageLeft(.restore)
        #expect(model.asksForPlace(on: .settings))
        #expect(!model.asksForPlace(on: .restore))
        model.placed(.failed)
        _ = await saving.value
        model.pageLeft(.restore)

        #expect(model.answer(on: .settings) == .copyNotSaved)
    }

    @Test("what the page said goes away when the page is left")
    func forgetsOnLeaving() async {
        _ = await saveCopy(.failed)

        model.pageLeft(.settings)

        #expect(model.answer(on: .settings) == nil)
    }

    private func saveCopy(_ placement: ExportModel.Placement) async -> Bool {
        let saving = Task { await model.saveCopy() }
        await model.wait { $0.fileToPlace != nil }
        model.placed(placement)
        return await saving.value
    }
}
