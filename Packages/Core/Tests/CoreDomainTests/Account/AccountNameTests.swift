import CoreDomain
import Testing

/// The name of an Account. `docs/product/accounts.md`, "The rules".
struct AccountNameTests {
    private let accounts = [
        Account(id: AccountID("cash"), name: "Efectivo", type: .cash),
        Account(id: AccountID("yape"), name: "Yape", type: .wallet),
        Account(id: AccountID("year"), name: "Año", type: .bank),
        Account(id: AccountID("bank"), name: "BCP", type: .bank),
    ]

    @Test("the spaces at the ends are removed and the rest is kept as typed")
    func trimsTheEnds() throws {
        #expect(try accounts.name("  Caja  Arequipa ", for: nil) == "Caja  Arequipa")
    }

    @Test("a name with only spaces is refused", arguments: ["", "   "])
    func refusesBlank(typed: String) {
        #expect(throws: DomainError.blankName) { try accounts.name(typed, for: nil) }
    }

    @Test("case and accents do not make another name", arguments: ["YAPE", "Yapé", " yape "])
    func refusesTaken(typed: String) {
        #expect(throws: DomainError.accountNameTaken) { try accounts.name(typed, for: nil) }
    }

    @Test("ñ makes another name")
    func keepsEnyeApart() throws {
        #expect(try accounts.name("Ano", for: nil) == "Ano")
    }

    @Test("another Account cannot take a name with ñ in other capitals")
    func foldsTheCaseOfEnye() {
        #expect(throws: DomainError.accountNameTaken) { try accounts.name("AÑO", for: AccountID("bank")) }
    }

    @Test("an Account keeps its own name with other capitals")
    func allowsOwnName() throws {
        #expect(try accounts.name("YAPE", for: AccountID("yape")) == "YAPE")
    }

    @Test("two named alike by a copy each keep that name")
    func allowsOwnNameBesideItsTwin() throws {
        let twins = accounts + [Account(id: AccountID("twin"), name: "Yape", type: .wallet)]

        #expect(try twins.name("YAPE", for: AccountID("twin")) == "YAPE")
    }

    @Test("an Account cannot take the name of another")
    func refusesAnothersName() {
        #expect(throws: DomainError.accountNameTaken) { try accounts.name("Yape", for: AccountID("bank")) }
    }

    @Test("thirty characters fit, spaces included, and one more does not")
    func limitsTyping() {
        let thirty = String(repeating: "a", count: 29) + " "

        #expect(Account.nameFits(thirty, replacing: String(repeating: "a", count: 29)))
        #expect(!Account.nameFits(thirty + "a", replacing: thirty))
    }

    @Test("a longer name from a copy can be shortened and cannot grow")
    func shortensALongName() {
        let forty = String(repeating: "a", count: 40)

        #expect(Account.nameFits(String(forty.dropLast()), replacing: forty))
        #expect(!Account.nameFits(forty + "a", replacing: forty))
    }

    @Test("another name or another type is a change")
    func seesAChange() {
        #expect(accounts[3].isChanged(name: "BBVA", type: .bank))
        #expect(accounts[3].isChanged(name: "BCP", type: .creditCard))
    }

    @Test("spaces at the ends are no change")
    func ignoresOuterSpaces() {
        #expect(!accounts[3].isChanged(name: "BCP ", type: .bank))
    }
}
