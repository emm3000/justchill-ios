import CoreDomain
import CoreTesting
import Testing

@testable import FeatureTransaction

struct SplitTextTests {
    @Test("each line says what the document says")
    func saysLines() throws {
        #expect(SplitLine.spendChanged.text == "El gasto cambió mientras lo repartías. Revisa las partes")
        #expect(SplitLine.notASpend.text == "Solo puedes repartir un gasto")
        #expect(
            SplitLine.sharesAboveSpend(by: try Amount(cents: 1)).text
                == "Las partes suman S/\u{00A0}0.01 más que el gasto")
        #expect(SplitLine.zeroShare.text == "Cada parte debe ser mayor a cero")
        #expect(SplitLine.zeroOwnShare.text == "Tu parte no puede quedar en cero")
        #expect(SplitLine.dateAfterToday.text == "No puedes registrar un movimiento con fecha futura")
        #expect(SplitLine.nameNotAdded("María").text == "Falta agregar a María")
    }

    @Test("a refused name says why")
    func saysRefusedNames() {
        #expect(SplitNameRefusal.personIsUser.text == "Tú ya estás en el reparto")
        #expect(SplitNameRefusal.alreadyIn.text == "Esa persona ya está en el reparto")
    }

    @Test("what can be saved says what they will owe, and what left the Account")
    func saysReady() throws {
        let split = try split(cents: 4_500, among: [.fixture("Ana", changedCents: 2_000), .fixture("Luis")])

        #expect(
            SplitLine.ready(split, liveAccountName: "Yape").text
                == "Te van a deber S/\u{00A0}32.50. Tu gasto baja a S/\u{00A0}12.50, "
                + "aunque de Yape salieron S/\u{00A0}45.00.")
        #expect(
            SplitLine.ready(split, liveAccountName: nil).text
                == "Te van a deber S/\u{00A0}32.50. Tu gasto baja a S/\u{00A0}12.50, aunque salieron S/\u{00A0}45.00.")
    }

    @Test("the way back says the Amount and how many debts")
    func saysWayBack() throws {
        let three = try split(among: [.fixture("Ana"), .fixture("Beto"), .fixture("Caro")])
        let start = "No hay Deshacer. Para volver atrás, pon otra vez S/\u{00A0}80.00 en el gasto y borra"

        #expect(three.wayBackText == "\(start) las 3 deudas.")
        #expect(try split(among: [.fixture("Ana")]).wayBackText == "\(start) la deuda.")
    }

    @Test("after saving it says what was split and what they owe")
    func saysSaved() throws {
        let split = try split(among: [.fixture("Ana"), .fixture("Beto"), .fixture("Caro")])

        #expect(SavedSplitText(split).text == "Repartiste S/\u{00A0}80.00. Te deben S/\u{00A0}60.00")
    }

    @Test("among whom it goes counts the user, and says when a Share was changed")
    func saysAmong() throws {
        #expect(try contents(among: []).amongText == "¿Con quiénes fue?")
        #expect(
            try contents(among: [.fixture("Ana"), .fixture("Beto"), .fixture("Caro")]).amongText
                == "Entre 4, en partes iguales")
        #expect(
            try contents(among: [.fixture("Ana", changedCents: 2_000), .fixture("Luis")]).amongText
                == "Entre 3, en partes distintas")
    }

    private func split(cents: Int64 = 8_000, among people: [SplitPerson]) throws -> Split {
        try Split(of: SplitFixture().makeLunch(cents: cents), among: people)
    }

    private func contents(among people: [SplitPerson]) throws -> SplitContents {
        let lunch = try SplitFixture().makeLunch()
        return SplitContents(
            spend: lunch, name: "Almuerzo", people: people, shares: SplitShares(of: lunch.amount, among: people),
            knownPeople: [])
    }
}
