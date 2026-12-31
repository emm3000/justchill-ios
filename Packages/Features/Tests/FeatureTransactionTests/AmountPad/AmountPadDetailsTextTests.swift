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

    @Test(
        "the Account has the symbol of its type",
        arguments: [(AccountType.cash, "banknote.fill"), (.bank, "building.columns.fill"), (.wallet, "smartphone")])
    func showsAccountType(type: AccountType, expected: String) {
        #expect(details(accountType: type, note: "").accountDetail.symbolName == expected)
    }

    @Test("another type of Account keeps the same detail")
    func keepsDetailWhenTypeChanges() {
        let cash = details(accountType: .cash, note: "").accountDetail
        let bank = details(accountType: .bank, note: "").accountDetail
        #expect(cash.id == bank.id)
    }

    private func details(accountType: AccountType = .wallet, note: String) -> PadDetails {
        let account = Account(id: AccountID("account"), name: "Yape", type: accountType)
        return PadDetails(account: account, dayText: "Ayer", note: note, onAccount: {}, onDay: {}, onNote: {})
    }
}
