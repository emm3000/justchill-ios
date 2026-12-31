import CoreDomain
import Testing

@testable import CoreUI

/// `docs/product/undo.md`, "What ends it".
@Suite(.timeLimit(.minutes(1)))
struct MessageEndTests {
    private let fixture = MessageFixture()
    private var model: MessageModel { fixture.model }

    @Test("a pad or a page that edits ends it, and closing that does not bring it back")
    func endsWhenEditing() {
        fixture.save()

        model.editingChanged(isEditing: true)
        #expect(model.offer == nil)
        model.editingChanged(isEditing: false)

        #expect(model.offer == nil)
    }

    @Test("what is saved on a pad is offered while the pad closes")
    func staysWhileThePadCloses() {
        model.editingChanged(isEditing: true)
        fixture.save()

        model.editingChanged(isEditing: false)

        #expect(model.offer != nil)
    }

    @Test("any other write to the ledger ends it")
    func endsWithAnotherWrite() async {
        fixture.save()
        let following = await fixture.follow()
        defer { following.cancel() }

        fixture.ledger.write()
        await model.wait { $0.offer == nil }

        await model.undo()
        #expect(fixture.undoneCount == 0)
    }

    @Test("something else done takes its place with 10 seconds of its own, and only that is undone")
    func givesWayToTheNext() async {
        var isFirstUndone = false
        model.offerUndo(of: "Borraste Cena, S/ 20.00", undo: { isFirstUndone = true })
        fixture.pass(.seconds(8))

        fixture.save("Borraste Almuerzo, S/ 18.00")
        fixture.pass(.seconds(9))
        #expect(model.offer?.text == "Borraste Almuerzo, S/ 18.00")
        await model.undo()

        #expect(fixture.undoneCount == 1)
        #expect(!isFirstUndone)
    }

    @Test("a message with no button leaves it as it was")
    func staysBesideANotice() {
        fixture.save()
        let before = model.offer

        model.say("No pudimos leer tus movimientos")

        #expect(model.offer == before)
        #expect(model.notice == .done("No pudimos leer tus movimientos"))
    }

    @Test("\"Descartar\" ends it and undoes nothing")
    func endsWhenDismissed() async {
        fixture.save()

        model.dismissOffer()
        await model.undo()

        #expect(model.offer == nil)
        #expect(fixture.undoneCount == 0)
    }

    @Test("a message with no button waits until the page that is open closes")
    func waitsUntilThePageCloses() {
        model.editingChanged(isEditing: true)
        model.say("Cambios guardados")
        #expect(model.notice == nil)
        fixture.pass(.seconds(60))

        model.editingChanged(isEditing: false)

        #expect(model.notice == .done("Cambios guardados"))
    }

    @Test("a message already read does not come back after a pad")
    func forgetsANoticeOnceSeen() {
        model.say("Cambios guardados")

        model.editingChanged(isEditing: true)
        model.editingChanged(isEditing: false)

        #expect(model.notice == nil)
    }
}
