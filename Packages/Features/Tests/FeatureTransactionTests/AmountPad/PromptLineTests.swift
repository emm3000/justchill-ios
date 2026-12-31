import CoreDomain
import Testing

@testable import FeatureTransaction

struct PromptLineTests {
    @Test(
        "each prompt says what the document says",
        arguments: [
            (AmountPadModel.Prompt.askAmount, MovementType.spend, "¿Cuánto fue?"),
            (.missingAmount, .spend, "¿Cuánto fue?"),
            (.askCategory, .spend, "¿En qué? Toca y queda guardado"),
            (.askCategory, .income, "¿De dónde vino? Toca y queda guardado"),
            (.askCategoryAgain, .spend, "Ya no está guardado. ¿En qué fue?"),
            (.askCategoryAgain, .income, "Ya no está guardado. ¿De dónde vino?"),
            (.saveFailed, .income, "No se guardó. Toca la categoría otra vez"),
            (.missingAccount, .spend, "Crea una cuenta primero"),
            (.alreadyNoted, .spend, "Ya lo habías anotado"),
        ])
    func says(prompt: AmountPadModel.Prompt, type: MovementType, expected: String) {
        #expect(PromptLine(prompt: prompt, type: type).text == expected)
    }

    @Test(
        "the answers to a tap are read aloud, the questions are not",
        arguments: [
            (AmountPadModel.Prompt.askAmount, false),
            (.missingAmount, true),
            (.askCategory, false),
            (.askCategoryAgain, false),
            (.saveFailed, true),
            (.missingAccount, true),
            (.alreadyNoted, true),
        ])
    func readsAnswersAloud(prompt: AmountPadModel.Prompt, isReadAloud: Bool) {
        #expect(PromptLine(prompt: prompt, type: .spend).isAnswer == isReadAloud)
    }
}
