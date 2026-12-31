import CoreDomain
import CoreTesting
import Testing

@testable import FeatureSettings

/// The name in the form of `docs/product/accounts.md`: "What is said", "The name" and their examples.
struct AccountFormNameTests {
    private let fixture: AccountsFixture

    init() throws {
        fixture = try AccountsFixture()
    }

    @Test("a new one with no name, or only spaces, is refused", arguments: ["", "   "])
    func refusesBlankName(typed: String) async {
        let accounts = fixture.makeRepository()
        let form = fixture.openForm(for: nil, in: accounts)
        form.changeName(to: typed)

        #expect(await form.save() == false)

        #expect(form.answer?.text == "Escribe un nombre")
        #expect(form.answer?.isAboutName == true)
        #expect(accounts.stored.count == 3)
    }

    @Test("a name that another one has is refused", arguments: ["Yape", "YAPE", "Yapé"])
    func refusesTakenName(typed: String) async {
        let form = fixture.openForm(for: fixture.bcp, in: fixture.makeRepository())
        form.changeName(to: typed)

        #expect(await form.save() == false)

        #expect(form.answer?.text == "Ya tienes una con ese nombre")
        #expect(form.answer?.isAboutName == true)
        #expect(form.name == typed)
    }

    @Test("what is said about the name leaves with the next letter")
    func forgetsAnswer() async {
        let form = fixture.openForm(for: nil, in: fixture.makeRepository())
        _ = await form.save()

        form.changeName(to: "C")

        #expect(form.answer == nil)
    }

    @Test("30 letters fit, and one more is refused whole")
    func refusesLongName() {
        let form = fixture.openForm(for: nil, in: fixture.makeRepository())
        let longest = String(repeating: "a", count: 30)
        form.changeName(to: longest)
        #expect(form.answer == nil)

        form.changeName(to: longest + "a")

        #expect(form.name == longest)
        #expect(form.answer?.text == "Caben 30 caracteres. Lo último no entró.")
        #expect(form.answer?.isAboutName == true)
    }

    @Test("a name of 40 letters from a copy can lose one, and not get it back")
    func shrinksLongName() {
        let copied = Account(id: AccountID("copied"), name: String(repeating: "a", count: 40), type: .bank)
        let form = fixture.openForm(for: copied, in: InMemoryAccountRepository(accounts: [copied]))
        #expect(form.name == copied.name)

        form.changeName(to: String(repeating: "a", count: 39))
        form.changeName(to: copied.name)

        #expect(form.name.count == 39)
        #expect(form.answer == .nameTooLong)
    }
}
