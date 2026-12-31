import CoreDomain
import CoreTesting
import Foundation
import Testing

@testable import FeatureSettings

/// "Guardar antes en un archivo" in `docs/product/copies.md`, "Saving the phone first" and "When something goes wrong".
@Suite(.timeLimit(.minutes(1)))
struct SaveFirstTests {
    private static let usualLine = "Así puedes volver a como está ahora"
    private static let savedLine = "Listo, ya guardaste lo de ahora"

    private let fixture: CopiesFixture
    private var phone: EditableLedger

    init() throws {
        phone = try CopiesFixture.phoneInUse()
        fixture = try CopiesFixture(phone: phone.ledger)
    }

    @Test("a phone that was saved is told, in the row and in what is lost, and nothing is replaced")
    func saves() async throws {
        let model = await fixture.ask()
        #expect(model.question?.savingLine == Self.usualLine)

        await saveFirst(model, .saved)

        let question = try #require(model.question)
        #expect(question.savingLine == Self.savedLine)
        #expect(question.answer == nil)
        #expect(
            LossText(question.onlyOnPhone, isPhoneSaved: question.isPhoneSaved).sentence
                == "2 movimientos, 1 deuda y 1 pago de otra deuda solo están aquí. "
                + "Se borran de este teléfono y quedan en el archivo que guardaste.")
        #expect(model.exports.secondLine == "La última vez, hoy")
        #expect(fixture.files.copied.map(\.ledger) == [phone.ledger])
        #expect(fixture.snapshots.stored == phone.ledger)
    }

    @Test("a cancelled save replaces nothing and says nothing")
    func cancels() async {
        let model = await fixture.ask()

        await saveFirst(model, .cancelled)

        #expect(model.question?.savingLine == Self.usualLine)
        #expect(model.question?.answer == nil)
        #expect(model.question?.step == .waiting)
        #expect(fixture.snapshots.stored == phone.ledger)
    }

    @Test("a save that fails replaces nothing and says so, on the question and not behind it")
    func fails() async {
        let model = await fixture.ask()

        await saveFirst(model, .failed)

        #expect(
            model.question?.answer?.text == "No pudimos guardar el archivo. Lo de este teléfono no cambió.")
        #expect(model.answer == nil)
        #expect(fixture.snapshots.stored == phone.ledger)
    }

    @Test("a second save that does not end well keeps what the first one said", arguments: [true, false])
    func keepsFirstSave(isCancelled: Bool) async {
        let model = await fixture.ask()
        await saveFirst(model, .saved)

        await saveFirst(model, isCancelled ? .cancelled : .failed)

        #expect(model.question?.savingLine == Self.savedLine)
    }

    @Test("a phone that changed since the first save is no longer the one in the file")
    mutating func forgetsFirstSave() async throws {
        let model = await fixture.ask()
        await saveFirst(model, .saved)
        phone.movements.append(try CopiesFixture.movement("mov-8"))
        fixture.snapshots.changeElsewhere(phone.ledger)

        await saveFirst(model, .cancelled)

        #expect(model.question?.savingLine == Self.usualLine)
        #expect(model.question?.answer == .changedMeanwhile)
        #expect(model.question?.phone == phone.ledger)
    }

    @Test("a phone that changed before the save shows its new figures, and the file has them")
    mutating func savesChangedPhone() async throws {
        let model = await fixture.ask()
        phone.movements.append(try CopiesFixture.movement("mov-8"))
        fixture.snapshots.changeElsewhere(phone.ledger)

        await saveFirst(model, .saved)

        #expect(model.question?.answer == .changedMeanwhile)
        #expect(model.question?.onlyOnPhone.movements == 3)
        #expect(model.question?.savingLine == Self.savedLine)
    }

    @Test("when it changed and the save failed, the figures are new and the text is the one of the save")
    mutating func failsOnChangedPhone() async throws {
        let model = await fixture.ask()
        phone.movements.append(try CopiesFixture.movement("mov-8"))
        fixture.snapshots.changeElsewhere(phone.ledger)

        await saveFirst(model, .failed)

        #expect(model.question?.answer == .notSaved)
        #expect(model.question?.onlyOnPhone.movements == 3)
    }

    @Test("a phone that cannot be compared again says so, and is not said to be saved", arguments: [true, false])
    func failsToCompare(isSaved: Bool) async {
        let model = await fixture.ask()

        await saveFirst(model, isSaved ? .saved : .cancelled) {
            fixture.snapshots.failReads(with: .storageFailure)
        }

        #expect(
            model.question?.answer?.text == "No pudimos volver a revisar este teléfono. No cambió nada.")
        #expect(model.question?.savingLine == Self.usualLine)
        #expect(fixture.snapshots.stored == phone.ledger)
    }

    @Test("saved, then a Movement is noted: nothing is replaced and it no longer says it was saved")
    mutating func refusesReplaceAfterSave() async throws {
        let model = await fixture.ask()
        await saveFirst(model, .saved)
        phone.movements.append(try CopiesFixture.movement("mov-8"))
        fixture.snapshots.changeElsewhere(phone.ledger)

        #expect(await model.replace() == nil)

        #expect(model.question?.answer == .changedMeanwhile)
        #expect(model.question?.savingLine == Self.usualLine)
        #expect(fixture.snapshots.stored == phone.ledger)
    }

    @Test("a Restore that fails takes away that the phone was saved")
    func forgetsSaveWhenReplacingFails() async {
        let model = await fixture.ask()
        await saveFirst(model, .saved)
        fixture.snapshots.failWrites(with: .storageFailure)

        _ = await model.replace()

        #expect(model.question?.savingLine == Self.usualLine)
    }

    @Test("while it saves, «Reemplazar todo» does nothing")
    func blocksReplacing() async {
        let model = await fixture.ask()
        let saving = Task { await model.saveFirst() }
        await model.exports.wait { $0.fileToPlace != nil }

        #expect(await model.replace() == nil)

        #expect(fixture.snapshots.stored == phone.ledger)
        #expect(model.question?.step == .savingFirst)
        model.exports.placed(.cancelled)
        _ = await saving.value
    }

    @Test("closed while it saves, the question does not come back and the page has to say that it was saved")
    func closesWhileSaving() async {
        let model = await fixture.ask()
        let saving = Task { await model.saveFirst() }
        await model.exports.wait { $0.fileToPlace != nil }

        model.close()
        model.exports.placed(.saved)

        #expect(await saving.value)
        #expect(model.phase == .idle)
        #expect(model.answer == nil)
    }

    @Test("closed while it saves, a failure is said on the page with the words of the copy")
    func saysFailureOnThePage() async {
        let model = await fixture.ask()
        let saving = Task { await model.saveFirst() }
        await model.exports.wait { $0.fileToPlace != nil }

        model.close()
        model.exports.placed(.failed)

        #expect(await !saving.value)
        #expect(model.phase == .idle)
        #expect(model.answer?.text == "No pudimos guardar tu copia. Prueba otra vez.")
    }

    @Test("the dialog of the question opens on its page and not on Ajustes, which stays under it")
    func asksForPlaceOnItsPage() async {
        let model = await fixture.ask()
        let saving = Task { await model.saveFirst() }
        await model.exports.wait { $0.fileToPlace != nil }

        #expect(model.exports.asksForPlace(on: .restore))
        #expect(!model.exports.asksForPlace(on: .settings))

        model.exports.placed(.saved)
        _ = await saving.value
        #expect(model.question?.isPhoneSaved == true)
    }

    @Test("Ajustes going away under the question does not give up its copy")
    func keepsCopyWhenSettingsLeaves() async {
        let model = await fixture.ask()
        let saving = Task { await model.saveFirst() }
        await model.exports.wait { $0.fileToPlace != nil }

        model.exports.pageLeft(.settings)

        #expect(model.exports.asksForPlace(on: .restore))
        model.exports.placed(.saved)
        _ = await saving.value
        #expect(model.question?.isPhoneSaved == true)
    }

    @Test("a failure said on the page is not said on Ajustes, which stays under it")
    func saysFailureOnItsPageOnly() async {
        let model = await fixture.ask()
        let saving = Task { await model.saveFirst() }
        await model.exports.wait { $0.fileToPlace != nil }
        model.close()
        model.exports.placed(.failed)
        _ = await saving.value

        #expect(model.answer == .export(.copyNotSaved))
        #expect(model.exports.answer(on: .settings) == nil)
    }

    @Test("when the page was left while the copy was made, its failure waits in Ajustes")
    func leavesFailureInSettings() async {
        let (gate, opening) = AsyncStream.makeStream(of: Void.self)
        let model = await fixture.ask()
        fixture.files.holdMaking(until: gate)
        let saving = Task { await model.saveFirst() }
        await model.exports.wait { $0.isMaking }
        model.close()

        model.pageLeft()
        opening.finish()

        #expect(await !saving.value)
        #expect(model.exports.answer(on: .settings) == .copyNotSaved)
        #expect(model.answer == nil)
    }

    /// `meanwhile` runs with the dialog open.
    private func saveFirst(
        _ model: RestoreModel, _ placement: ExportModel.Placement, meanwhile: () -> Void = {}
    ) async {
        let saving = Task { await model.saveFirst() }
        await model.exports.wait { $0.fileToPlace != nil }
        meanwhile()
        model.exports.placed(placement)
        _ = await saving.value
    }
}
