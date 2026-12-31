import CoreDomain
import Testing

@testable import CoreUI

/// `docs/product/undo.md`, "VoiceOver".
@Suite(.timeLimit(.minutes(1)))
struct MessageAnnouncementTests {
    private static let failureText = "No se pudo deshacer. Prueba otra vez"

    private let fixture = MessageFixture()
    private var model: MessageModel { fixture.model }

    @Test("each offer is read aloud, also with the same text as the one before")
    func readsEachOffer() {
        fixture.save()
        let first = model.announcement
        #expect(first?.text == "Guardaste S/ 18.00 en Comida")

        fixture.save()

        #expect(model.announcement?.text == first?.text)
        #expect(model.announcement != first)
    }

    @Test("trying again shows the failure and reads nothing until it is known how it went")
    func readsNothingWhileItTriesAgain() async {
        let (gate, continuation) = AsyncStream.makeStream(of: Void.self)
        fixture.failure = .storageFailure
        fixture.save()
        await model.undo()
        let failure = model.announcement
        #expect(failure?.text == Self.failureText)
        fixture.gate = gate

        fixture.failure = nil
        let undoing = Task { await model.undo() }
        await model.wait { $0.offer?.isUndoing == true }
        #expect(model.offer?.shownText == Self.failureText)
        #expect(model.announcement == failure)
        continuation.finish()
        await undoing.value

        #expect(model.announcement == failure)
    }

    @Test("a second failure is read aloud again")
    func readsEachFailure() async {
        fixture.failure = .storageFailure
        fixture.save()
        await model.undo()
        let first = model.announcement

        await model.undo()

        #expect(model.announcement?.text == Self.failureText)
        #expect(model.announcement != first)
    }

    @Test("a message with no button is read aloud when it is seen, not while a page is open")
    func readsANoticeOnceSeen() {
        model.editingChanged(isEditing: true)
        model.say("Cambios guardados")
        #expect(model.announcement == nil)

        model.editingChanged(isEditing: false)

        #expect(model.announcement?.text == "Cambios guardados")
    }
}
