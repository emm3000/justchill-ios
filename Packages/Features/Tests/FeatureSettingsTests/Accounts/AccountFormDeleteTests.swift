import CoreDomain
import CoreTesting
import Testing

@testable import FeatureSettings

/// `docs/product/accounts.md`, "Deleting".
@Suite(.timeLimit(.minutes(1)))
struct AccountFormDeleteTests {
    private let fixture: AccountsFixture

    init() throws {
        fixture = try AccountsFixture()
    }

    @Test("one with no Movements is deleted")
    func deletes() async {
        let accounts = fixture.makeRepository()
        let form = fixture.openForm(for: fixture.bcp, in: accounts)
        #expect(form.deletionRefusal == nil)

        #expect(await form.delete())

        #expect(accounts.stored == [fixture.cash, fixture.yape])
    }

    @Test("one with Movements says how many, and is not deleted")
    func refusesUsedOne() async throws {
        let accounts = fixture.makeRepository()
        let form = fixture.openForm(for: fixture.yape, in: accounts)

        #expect(try refusalText(of: form) == "No se puede borrar: 214 movimientos dicen que pagaste con Yape.")
        #expect(await form.delete() == false)
        #expect(accounts.stored.count == 3)
    }

    @Test("the only one says so, whatever Movements it has")
    func refusesOnlyOne() throws {
        let form = AccountFormModel(
            account: fixture.cash,
            among: [CountedAccount(account: fixture.cash, movements: 141)],
            repository: InMemoryAccountRepository(accounts: [fixture.cash])
        )

        #expect(
            try refusalText(of: form) == "No se puede borrar: es la única que tienes. Agrega otra antes.")
    }

    @Test("a new one has nothing to delete")
    func ignoresNewOne() async {
        let accounts = fixture.makeRepository()
        let form = fixture.openForm(for: nil, in: accounts)

        #expect(form.deletionRefusal == nil)
        #expect(await form.delete() == false)
        #expect(accounts.stored.count == 3)
    }

    @Test("a Movement noted while the form is open takes the button away, and its delete gives it back")
    func followsLedger() async throws {
        let accounts = fixture.makeRepository()
        let form = fixture.openForm(for: fixture.bcp, in: accounts)
        let reading = Task { await form.observe() }
        defer { reading.cancel() }

        accounts.changeMovementCount(of: fixture.bcp.id, to: 1)
        await form.wait { $0.deletionRefusal != nil }
        #expect(try refusalText(of: form) == "No se puede borrar: 1 movimiento dice que pagaste con BCP.")

        accounts.changeMovementCount(of: fixture.bcp.id, to: 0)
        await form.wait { $0.deletionRefusal == nil }
    }

    @Test("a Movement that arrives between the tap and the write stops the delete, and says so")
    func refusesAtWrite() async throws {
        let accounts = fixture.makeRepository()
        // The form does not hear of it: nobody reads for it here.
        accounts.changeMovementCount(of: fixture.bcp.id, to: 1)
        let form = fixture.openForm(for: fixture.bcp, in: accounts)

        #expect(await form.delete() == false)

        #expect(try refusalText(of: form) == "No se puede borrar: 1 movimiento dice que pagaste con BCP.")
        #expect(form.answer == nil)
        #expect(form.acceptsTaps)
        #expect(accounts.stored.count == 3)
    }

    @Test("another delete that leaves it alone stops the delete, and says so")
    func refusesLastOneAtWrite() async throws {
        let form = fixture.openForm(for: fixture.bcp, in: InMemoryAccountRepository(accounts: [fixture.bcp]))

        #expect(await form.delete() == false)

        #expect(
            try refusalText(of: form) == "No se puede borrar: es la única que tienes. Agrega otra antes.")
    }

    @Test("one that is already gone closes the form as if it had been deleted now")
    func deletesGoneOne() async {
        let form = fixture.openForm(
            for: fixture.bcp, in: InMemoryAccountRepository(accounts: [fixture.cash, fixture.yape]))

        #expect(await form.delete())
    }

    @Test("a delete that fails is said over the action")
    func saysFailure() async {
        let form = fixture.openForm(for: fixture.bcp, in: fixture.makeRepository(writeFailure: .storageFailure))

        #expect(await form.delete() == false)

        #expect(form.answer?.text == "No se borró. Prueba otra vez")
        #expect(form.answer?.isAboutName == false)
        #expect(form.acceptsTaps)
    }

    private func refusalText(of form: AccountFormModel) throws -> String {
        let account = try #require(form.account)
        return DeletionRefusalText(try #require(form.deletionRefusal), of: account.name).text
    }
}
