import CoreDomain
import Testing

@testable import CoreUI

/// `docs/product/undo.md`, "How long" and "With VoiceOver on it does not end by time".
@Suite(.timeLimit(.minutes(1)))
struct MessageTimeTests {
    private let fixture = MessageFixture()
    private var model: MessageModel { fixture.model }

    @Test("9 seconds after a save, \"Deshacer\" works")
    func worksInTime() async {
        fixture.save()
        fixture.pass(.seconds(9))

        await model.undo()

        #expect(fixture.undoneCount == 1)
        #expect(model.offer == nil)
    }

    @Test("after 10 seconds it is gone")
    func endsAfterTenSeconds() {
        fixture.save()
        #expect(model.nextEnd != nil)

        fixture.pass(.seconds(10))

        #expect(model.offer == nil)
        #expect(model.nextEnd == nil)
    }

    @Test("a tap that arrives when the time is over undoes nothing")
    func refusesALateTap() async {
        fixture.save()
        fixture.passUnnoticed(.seconds(11))

        await model.undo()

        #expect(fixture.undoneCount == 0)
        #expect(model.offer == nil)
    }

    @Test("4 seconds here and 3 in the background leave 3 more")
    func keepsRunningInTheBackground() {
        fixture.save()
        fixture.pass(.seconds(4))
        fixture.passUnnoticed(.seconds(3))
        model.endWhatIsOver()
        #expect(model.offer != nil)

        fixture.pass(.seconds(3))

        #expect(model.offer == nil)
    }

    @Test("once \"Deshacer\" was tapped, the time no longer cuts it")
    func undoesPastItsTime() async {
        let (gate, continuation) = AsyncStream.makeStream(of: Void.self)
        fixture.save(gate: gate)
        fixture.pass(.seconds(9))
        let undoing = Task { await model.undo() }
        await model.wait { $0.offer?.isUndoing == true }

        fixture.pass(.seconds(5))
        #expect(model.offer?.isUndoing == true)
        continuation.finish()
        await undoing.value

        #expect(fixture.padsBrought == 1)
    }

    @Test("with VoiceOver on, it is still there a minute later")
    func staysWithVoiceOver() {
        model.voiceOverChanged(isOn: true)
        fixture.save()

        fixture.pass(.seconds(60))

        #expect(model.offer != nil)
    }

    @Test("VoiceOver turned on while it shows stops its time")
    func stopsWithVoiceOver() {
        fixture.save()
        fixture.pass(.seconds(9))
        model.voiceOverChanged(isOn: true)

        fixture.pass(.seconds(60))

        #expect(model.offer != nil)
    }

    @Test("VoiceOver turned on when the time is over does not bring it back")
    func staysOverWithVoiceOver() {
        fixture.save()
        fixture.passUnnoticed(.seconds(10))

        model.voiceOverChanged(isOn: true)

        #expect(model.offer == nil)
    }

    @Test("VoiceOver turned off gives it 10 whole seconds")
    func startsAgainWithoutVoiceOver() {
        model.voiceOverChanged(isOn: true)
        fixture.save()
        fixture.pass(.seconds(60))
        model.voiceOverChanged(isOn: false)

        fixture.pass(.seconds(9))
        #expect(model.offer != nil)
        fixture.pass(.seconds(1))

        #expect(model.offer == nil)
    }

    @Test("VoiceOver turned off while it undoes does not start its time")
    func keepsUndoingWithoutVoiceOver() async {
        let (gate, continuation) = AsyncStream.makeStream(of: Void.self)
        model.voiceOverChanged(isOn: true)
        fixture.save(gate: gate)
        let undoing = Task { await model.undo() }
        await model.wait { $0.offer?.isUndoing == true }
        model.voiceOverChanged(isOn: false)

        fixture.pass(.seconds(10))
        continuation.finish()
        await undoing.value

        #expect(fixture.padsBrought == 1)
    }

    @Test("a message with no button leaves after 4 seconds")
    func endsNotice() {
        model.say("Cambios guardados")
        fixture.pass(.seconds(3))
        #expect(model.notice == .done("Cambios guardados"))

        fixture.pass(.seconds(1))

        #expect(model.notice == nil)
    }

    @Test("a message with no button said in the background waits for the person, with its 4 seconds whole")
    func noticeWaitsInTheBackground() {
        model.backgroundChanged(isInBackground: true)
        model.say("Volvió tu copia del 15 de diciembre")
        #expect(model.notice == nil)
        #expect(model.announcement == nil)
        fixture.pass(.seconds(60))

        model.backgroundChanged(isInBackground: false)

        #expect(model.announcement?.text == "Volvió tu copia del 15 de diciembre")
        fixture.pass(.seconds(3))
        #expect(model.notice == .done("Volvió tu copia del 15 de diciembre"))
        fixture.pass(.seconds(1))
        #expect(model.notice == nil)
    }

    @Test("one that was already on screen keeps its time in the background")
    func noticeKeepsItsTime() {
        model.say("Cambios guardados")
        fixture.pass(.seconds(2))
        model.backgroundChanged(isInBackground: true)
        fixture.passUnnoticed(.seconds(1))
        model.backgroundChanged(isInBackground: false)
        #expect(model.notice != nil)

        fixture.pass(.seconds(1))

        #expect(model.notice == nil)
    }

    @Test("one that waits through the background still waits for the pad that is open")
    func noticeWaitsForThePadToo() {
        model.editingChanged(isEditing: true)
        model.backgroundChanged(isInBackground: true)
        model.say("Volvió tu copia del 15 de diciembre")

        model.backgroundChanged(isInBackground: false)
        #expect(model.notice == nil)
        model.editingChanged(isEditing: false)

        #expect(model.notice != nil)
    }

    @Test("an offer made in the background does not wait")
    func offerDoesNotWait() {
        model.backgroundChanged(isInBackground: true)
        fixture.save()
        fixture.pass(.seconds(10))

        model.backgroundChanged(isInBackground: false)

        #expect(model.offer == nil)
    }
}
