import CoreDomain
import Testing

@testable import CoreUI

struct MessageTextTests {
    private let fixture = MessageFixture()
    private var model: MessageModel { fixture.model }

    @Test("an offer says what was done, and after a failure that it can be tried again")
    func saysTheOffer() async {
        fixture.failure = .storageFailure
        fixture.save("Borraste Almuerzo, S/ 18.00")
        #expect(model.offer?.shownText == "Borraste Almuerzo, S/ 18.00")

        await model.undo()

        #expect(model.offer?.shownText == "No se pudo deshacer. Prueba otra vez")
    }

    @Test("a failure whose message had ended asks for nothing")
    func saysTheNotice() {
        #expect(MessageModel.Notice.undoFailed.text == "No se pudo deshacer")
    }
}
