import CoreDomain
import Testing

@testable import FeatureTransaction

struct AmountPadDetailsTextTests {
    @Test(
        "the list of Accounts is titled by the question of the type",
        arguments: [(MovementType.spend, "¿Con qué pagaste?"), (.income, "¿Dónde entró?")])
    func asksByType(type: MovementType, expected: String) {
        #expect(type.accountQuestion == expected)
    }

    @Test("the day is spoken as a question and its answer")
    func speaksDay() {
        #expect(details(note: "").spokenDay == "Cuándo: ayer")
    }

    @Test("with no note its detail is spoken as the way to add one")
    func speaksNoNote() {
        #expect(details(note: "").spokenNote == "Agregar una nota")
    }

    @Test("a note is spoken with its text")
    func speaksNote() {
        #expect(details(note: "Menú con Ana").spokenNote == "Nota: Menú con Ana")
    }

    private func details(note: String) -> PadDetails {
        PadDetails(accountName: "Yape", dayText: "Ayer", note: note, onAccount: {}, onDay: {}, onNote: {})
    }
}
