import CoreDomain
import Testing

@testable import CoreUI

/// `docs/product/undo.md`, "What the person sees".
@Suite(.timeLimit(.minutes(1)))
struct MessageUndoTests {
    private let fixture = MessageFixture()
    private var model: MessageModel { fixture.model }

    @Test("its own write does not count as another: the message leaves and the pad comes back")
    func undoes() async {
        fixture.save()
        let following = await fixture.follow()
        defer { following.cancel() }

        await model.undo()

        #expect(model.offer == nil)
        #expect(model.notice == nil)
        #expect(fixture.padsBrought == 1)
    }

    @Test("more taps while it undoes do nothing")
    func undoesOnce() async {
        let (gate, continuation) = AsyncStream.makeStream(of: Void.self)
        fixture.save(gate: gate)
        let undoing = Task { await model.undo() }
        await model.wait { $0.offer?.isUndoing == true }

        await model.undo()
        model.dismissOffer()
        #expect(model.offer?.isUndoing == true)
        continuation.finish()
        await undoing.value

        #expect(fixture.undoneCount == 1)
    }

    @Test("a failure offers it again with its whole time, and a second try 8 seconds later works")
    func triesAgain() async {
        fixture.failure = .storageFailure
        fixture.save()
        let following = await fixture.follow()
        defer { following.cancel() }
        fixture.pass(.seconds(9))
        await model.undo()
        #expect(model.offer?.hasFailed == true)
        #expect(model.notice == nil)

        fixture.failure = nil
        fixture.pass(.seconds(8))
        await model.undo()

        #expect(fixture.undoneCount == 1)
        #expect(model.offer == nil)
    }

    @Test("refused because of another write, it had ended with that write: no button")
    func saysRefused() async {
        let (gate, continuation) = AsyncStream.makeStream(of: Void.self)
        fixture.save(gate: gate)
        let following = await fixture.follow()
        defer { following.cancel() }
        let undoing = Task { await model.undo() }
        await model.wait { $0.offer?.isUndoing == true }

        fixture.ledger.write()
        fixture.failure = .changedSinceShown
        continuation.finish()
        await undoing.value

        #expect(model.offer == nil)
        #expect(model.notice == .undoFailed)
        #expect(fixture.padsBrought == 0)
    }

    @Test("a pad opened while it undoes: what was undone stays undone, and no pad opens by itself")
    func bringsNoPadOverAnother() async {
        let (gate, continuation) = AsyncStream.makeStream(of: Void.self)
        fixture.save(gate: gate)
        let undoing = Task { await model.undo() }
        await model.wait { $0.offer?.isUndoing == true }

        model.editingChanged(isEditing: true)
        continuation.finish()
        await undoing.value

        #expect(fixture.undoneCount == 1)
        #expect(fixture.padsBrought == 0)
    }

    @Test("a failure with a pad open waits, and is said when the pad closes")
    func saysFailureAfterThePad() async {
        let (gate, continuation) = AsyncStream.makeStream(of: Void.self)
        fixture.failure = .storageFailure
        fixture.save(gate: gate)
        let undoing = Task { await model.undo() }
        await model.wait { $0.offer?.isUndoing == true }
        model.editingChanged(isEditing: true)
        continuation.finish()
        await undoing.value
        #expect(model.notice == nil)

        model.editingChanged(isEditing: false)

        #expect(model.notice == .undoFailed)
    }

    @Test("an undo that ends late leaves alone the message that came after it")
    func leavesTheNextAlone() async {
        let (gate, continuation) = AsyncStream.makeStream(of: Void.self)
        fixture.save("Guardaste S/ 18.00 en Comida", gate: gate)
        let undoing = Task { await model.undo() }
        await model.wait { $0.offer?.isUndoing == true }

        fixture.save("Borraste Cena, S/ 20.00")
        continuation.finish()
        await undoing.value

        #expect(model.offer?.text == "Borraste Cena, S/ 20.00")
        #expect(model.offer?.isUndoing == false)
        #expect(fixture.padsBrought == 0)
    }
}
