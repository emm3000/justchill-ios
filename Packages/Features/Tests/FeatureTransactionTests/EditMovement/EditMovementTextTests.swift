import CoreDomain
import Testing

@testable import FeatureTransaction

struct EditMovementTextTests {
    @Test("the words of a Spend")
    func saysSpend() {
        let type = MovementType.spend

        #expect(type.name == "Gasto")
        #expect(type.categoryLabel == "En qué")
        #expect(type.accountLabel == "Con qué")
        #expect(type.savedCategoryQuestion == "¿En qué fue?")
        #expect(type.accountQuestion == "¿Con qué pagaste?")
        #expect(type.spokenDelete == "Borrar gasto")
        #expect(type.lossWarning == "Se pierde lo que cambiaste en este gasto.")
    }

    @Test("the words of an Income")
    func saysIncome() {
        let type = MovementType.income

        #expect(type.name == "Ingreso")
        #expect(type.categoryLabel == "De dónde vino")
        #expect(type.accountLabel == "Dónde entró")
        #expect(type.savedCategoryQuestion == "¿De dónde vino?")
        #expect(type.accountQuestion == "¿Dónde entró?")
        #expect(type.spokenDelete == "Borrar ingreso")
        #expect(type.lossWarning == "Se pierde lo que cambiaste en este ingreso.")
    }

    @Test(
        "each answer says what the document says",
        arguments: [
            (EditMovementModel.Answer.dayNotReached, "Ese día aún no llega. Elige otro"),
            (.saveFailed, "No se guardó. Prueba otra vez"),
            (.deleteFailed, "No se borró. Prueba otra vez"),
            (.missingAccount, "Elige una cuenta primero"),
            (.noAccounts, "Crea una cuenta primero"),
        ])
    func saysAnswer(answer: EditMovementModel.Answer, expected: String) {
        #expect(AnswerLine(answer: answer).text == expected)
    }
}
