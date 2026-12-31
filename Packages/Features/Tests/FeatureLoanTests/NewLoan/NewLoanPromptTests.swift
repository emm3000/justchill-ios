import CoreDomain
import CoreTesting
import CoreUI
import Testing

@testable import FeatureLoan

/// The table of prompts of the pad of a new debt in `docs/product/debts.md`.
@Suite(.timeLimit(.minutes(1)))
struct NewLoanPromptTests {
    private let fixture: LoanFixture

    init() throws {
        fixture = try LoanFixture()
    }

    @Test("with no Amount it asks for it, and with one it asks for the Person")
    func asks() {
        let model = fixture.makeNewLoanModel()
        #expect(model.prompt == .askAmount)

        model.type(.five)

        #expect(model.prompt == .askPerson)
    }

    @Test("a tap on a Person with no Amount saves nothing and calls attention", arguments: [[], [Digit.zero]])
    func callsAttention(typed: [Digit]) async {
        let loans = fixture.makeRepository()
        let model = fixture.makeNewLoanModel(loans: loans)
        for digit in typed { model.press(.digit(digit)) }

        let saved = await model.save(with: fixture.ana)

        #expect(saved == nil)
        #expect(loans.stored.loans.isEmpty)
        #expect(model.prompt == .missingAmount)
    }

    @Test("\"Otra persona\" with no Amount does not open and calls attention")
    func keepsOtherPersonClosed() {
        let model = fixture.makeNewLoanModel()

        #expect(!model.openOtherPerson())
        #expect(model.prompt == .missingAmount)
    }

    @Test("attention ends above zero, and deleting goes back to the quiet question")
    func endsAttention() async {
        let model = fixture.makeNewLoanModel()
        _ = await model.save(with: fixture.ana)

        model.type(.zero)
        #expect(model.prompt == .missingAmount)
        model.type(.five)
        #expect(model.prompt == .askPerson)
        model.press(.delete)
        #expect(model.prompt == .askAmount)
    }

    @Test("a save that failed says so, also with another Amount, until the next try")
    func saysSaveFailed() async {
        let loans = fixture.makeRepository(writeFailure: .storageFailure)
        let model = fixture.makeNewLoanModel(loans: loans)
        model.type(.five)

        _ = await model.save(with: fixture.ana)
        #expect(model.prompt == .saveFailed)
        model.type(.zero)
        #expect(model.prompt == .saveFailed)
        loans.stopFailing()
        _ = await model.save(with: fixture.ana)

        #expect(model.prompt == .askPerson)
    }

    @Test("the failure leaves when a detail or \"Otra persona\" is opened", arguments: [true, false])
    func forgetsFailure(opensDetail: Bool) async {
        let model = await makeModelThatFailedToSave()

        if opensDetail { model.openDetail() } else { #expect(model.openOtherPerson()) }

        #expect(model.prompt == .askPerson)
    }

    @Test("after a failed save, deleting the Amount shows the quiet question")
    func quietAfterFailure() async {
        let model = await makeModelThatFailedToSave()

        model.press(.delete)

        #expect(model.prompt == .askAmount)
    }

    @Test(
        "each prompt says what the document says",
        arguments: [
            (NewLoanModel.Prompt.askAmount, LoanDirection.lent, "¿Cuánto fue?", PadLine.Tone.quiet),
            (.missingAmount, .lent, "¿Cuánto fue?", .attention),
            (.askPerson, .lent, "¿A quién? Toca y queda guardado", .normal),
            (.askPerson, .borrowed, "¿Quién te prestó? Toca y queda guardado", .normal),
            (.askPersonAgain, .lent, "Ya no está guardado. ¿A quién fue?", .normal),
            (.askPersonAgain, .borrowed, "Ya no está guardado. ¿Quién te prestó?", .normal),
            (.saveFailed, .lent, "No se guardó. Toca a la persona otra vez", .failure),
        ])
    func says(prompt: NewLoanModel.Prompt, direction: LoanDirection, text: String, tone: PadLine.Tone) {
        #expect(prompt.text(direction) == text)
        #expect(prompt.tone == tone)
    }

    @Test(
        "the answers to a tap are read aloud, the questions are not",
        arguments: [
            (NewLoanModel.Prompt.askAmount, false), (.missingAmount, true), (.askPerson, false),
            (.askPersonAgain, false), (.saveFailed, true),
        ])
    func readsAnswersAloud(prompt: NewLoanModel.Prompt, isReadAloud: Bool) {
        #expect(prompt.isAnswer == isReadAloud)
    }

    /// With S/ 5.00 typed.
    private func makeModelThatFailedToSave() async -> NewLoanModel {
        let model = fixture.makeNewLoanModel(loans: fixture.makeRepository(writeFailure: .storageFailure))
        model.type(.five)
        _ = await model.save(with: fixture.ana)
        return model
    }
}
