import CoreDomain
import CoreTesting
import Testing

@testable import FeatureLoan

/// "Otra persona" on the pad of a new debt. `docs/product/debts.md`.
@Suite(.timeLimit(.minutes(1)))
struct OtherPersonTests {
    private let fixture: LoanFixture

    init() throws {
        fixture = try LoanFixture()
    }

    @Test("a new name is saved without its outer spaces")
    func savesNewPerson() async {
        let model = makeOpenModel()
        model.changeName(to: "  Marta Ríos ")

        #expect(await model.saveWithTypedName()?.person.name == "Marta Ríos")
    }

    @Test("somebody already known, written another way, is saved with the name they have")
    func savesKnownPerson() async throws {
        let model = makeOpenModel(loans: fixture.makeRepository(try AnaLoans.both()))
        model.changeName(to: "ana torres")

        #expect(await model.saveWithTypedName()?.person.name == "Ana Torres")
    }

    @Test(
        "a name with only spaces is blank", arguments: [("", true), (" \u{00A0} ", true), ("Tú", false), ("A", false)])
    func knowsBlankName(name: String, isBlank: Bool) {
        let model = makeOpenModel()

        model.changeName(to: name)

        #expect(model.isNameBlank == isBlank)
    }

    @Test("\"Tú\" is refused, and the refusal leaves when the name changes", arguments: ["Tú", "tu", "TÚ", " Tú "])
    func refusesUser(name: String) async {
        let loans = fixture.makeRepository()
        let model = makeOpenModel(loans: loans)
        model.changeName(to: name)

        #expect(await model.saveWithTypedName() == nil)
        #expect(loans.stored.loans.isEmpty)
        #expect(model.refusal == .personIsUser)
        #expect(model.acceptsTaps)

        model.changeName(to: "Tulio")
        #expect(model.refusal == nil)
    }

    @Test("a failed save is said there, and leaves when the name changes or \"Otra persona\" is opened again")
    func saysSaveFailed() async {
        let model = makeOpenModel(loans: fixture.makeRepository(writeFailure: .storageFailure))
        model.changeName(to: "Luis")

        _ = await model.saveWithTypedName()
        #expect(model.refusal == .saveFailed)
        model.changeName(to: "Luisa")
        #expect(model.refusal == nil)

        _ = await model.saveWithTypedName()
        #expect(model.refusal == .saveFailed)
        #expect(model.openOtherPerson())
        #expect(model.refusal == nil)
        #expect(model.typedName == "Luisa")
    }

    @Test(
        "the known people are those whose name has what is typed, and everybody with nothing typed",
        arguments: [("", ["Ana Torres", "Luis"]), ("TOR", ["Ana Torres"]), ("í", ["Luis"]), ("x", [])])
    func findsPeople(typed: String, expected: [String]) async throws {
        let luis = try LoanWithPayments.fixture("luis", person: "Luis", cents: 100, on: "2026-12-02")
        let model = makeOpenModel(loans: fixture.makeRepository(try AnaLoans.both() + [luis]))
        let observing = await model.open()
        defer { observing.cancel() }

        model.changeName(to: typed)

        #expect(model.foundPeople.map(\.name) == expected)
    }

    @Test(
        "each refusal says what the document says",
        arguments: [
            (NewLoanModel.Refusal.personIsUser, "Tú no puedes ser la otra persona"),
            (.saveFailed, "No se guardó. Prueba otra vez"),
        ])
    func says(refusal: NewLoanModel.Refusal, expected: String) {
        #expect(refusal.text == expected)
    }

    @Test(
        "its title is the question of the direction",
        arguments: [(LoanDirection.lent, "¿A quién le prestaste?"), (.borrowed, "¿Quién te prestó?")])
    func asks(direction: LoanDirection, expected: String) {
        #expect(direction.whoQuestionInFull == expected)
    }

    /// With S/ 5.00 typed, and "Otra persona" open.
    private func makeOpenModel(loans: InMemoryLoanRepository? = nil) -> NewLoanModel {
        let model = fixture.makeNewLoanModel(loans: loans)
        model.type(.five)
        _ = model.openOtherPerson()
        return model
    }
}
