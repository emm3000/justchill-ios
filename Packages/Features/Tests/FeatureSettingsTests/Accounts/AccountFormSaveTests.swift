import CoreDomain
import CoreTesting
import Testing

@testable import FeatureSettings

/// Adding and changing in the form of `docs/product/accounts.md`.
@Suite(.timeLimit(.minutes(1)))
struct AccountFormSaveTests {
    private let fixture: AccountsFixture

    init() throws {
        fixture = try AccountsFixture()
    }

    @Test("a new one starts as a Banco with no name, and can be saved at once")
    func startsNew() {
        let form = fixture.openForm(for: nil, in: fixture.makeRepository())

        #expect(form.name.isEmpty)
        #expect(form.type == .bank)
        #expect(form.canSave)
    }

    @Test("a new one is stored without the spaces at the ends of its name")
    func addsAccount() async throws {
        let accounts = fixture.makeRepository()
        let form = fixture.openForm(for: nil, in: accounts)
        form.changeName(to: "  Caja Arequipa ")

        #expect(await form.save())

        let added = try #require(accounts.stored.last)
        #expect(added.name == "Caja Arequipa")
        #expect(added.type == .bank)
    }

    @Test("an existing one opens with its name and its type, and nothing to save")
    func startsWithStored() {
        let form = fixture.openForm(for: fixture.yape, in: fixture.makeRepository())

        #expect(form.name == "Yape")
        #expect(form.type == .wallet)
        #expect(!form.canSave)
    }

    @Test("another type is a change, and putting it back is none")
    func comparesType() {
        let form = fixture.openForm(for: fixture.bcp, in: fixture.makeRepository())

        form.pick(.creditCard)
        #expect(form.canSave)

        form.pick(.bank)
        #expect(!form.canSave)
    }

    @Test("a space at the end of the name is no change")
    func ignoresOuterSpaces() {
        let form = fixture.openForm(for: fixture.bcp, in: fixture.makeRepository())

        form.changeName(to: "BCP ")

        #expect(!form.canSave)
    }

    @Test("its own name in capitals is saved")
    func savesOwnName() async {
        let accounts = fixture.makeRepository()
        let form = fixture.openForm(for: fixture.yape, in: accounts)
        form.changeName(to: "YAPE")

        #expect(await form.save())

        #expect(accounts.stored[1] == Account(id: fixture.yape.id, name: "YAPE", type: .wallet))
    }

    @Test("a new one that could not be added is said over the action, and what was typed stays")
    func saysAddFailure() async {
        let form = fixture.openForm(for: nil, in: fixture.makeRepository(writeFailure: .storageFailure))
        form.changeName(to: "Caja Arequipa")

        #expect(await form.save() == false)

        #expect(form.answer?.text == "No se agregó. Prueba otra vez")
        #expect(form.answer?.isAboutName == false)
        #expect(form.name == "Caja Arequipa")
        #expect(form.acceptsTaps)
    }

    @Test("a change that could not be saved is said over the action")
    func saysSaveFailure() async {
        let form = fixture.openForm(for: fixture.bcp, in: fixture.makeRepository(writeFailure: .storageFailure))
        form.pick(.creditCard)

        #expect(await form.save() == false)

        #expect(form.answer?.text == "No se guardó. Prueba otra vez")
        #expect(form.answer?.isAboutName == false)
        #expect(form.type == .creditCard)
    }

    @Test("a change of one that is no longer there is said over the action")
    func saysGone() async {
        let gone = Account(id: AccountID("gone"), name: "Interbank", type: .bank)
        let form = fixture.openForm(for: gone, in: fixture.makeRepository())
        form.pick(.creditCard)

        #expect(await form.save() == false)

        #expect(form.answer?.text == "Esta cuenta ya no está")
        #expect(form.answer?.isAboutName == false)
    }

    @Test("a second tap while it saves writes once")
    func savesOnce() async {
        let (gate, opening) = AsyncStream<Void>.makeStream()
        let accounts = fixture.makeRepository(writeGate: gate)
        let form = fixture.openForm(for: nil, in: accounts)
        form.changeName(to: "Caja Arequipa")

        let first = Task { await form.save() }
        await form.wait { !$0.acceptsTaps }
        // It returns at once: were it to write, it would wait here for ever.
        #expect(await form.save() == false)
        opening.finish()

        #expect(await first.value)
        #expect(accounts.stored.map(\.name) == ["Efectivo", "Yape", "BCP", "Caja Arequipa"])
    }

    @Test("nothing in the form changes while it saves")
    func holdsWhileSaving() async {
        let (gate, opening) = AsyncStream<Void>.makeStream()
        let form = fixture.openForm(for: fixture.bcp, in: fixture.makeRepository(writeGate: gate))
        form.pick(.creditCard)
        let saving = Task { await form.save() }
        await form.wait { !$0.acceptsTaps }

        form.changeName(to: "Otra")
        form.pick(.cash)

        #expect(form.name == "BCP")
        #expect(form.type == .creditCard)
        #expect(await form.delete() == false)
        opening.finish()
        #expect(await saving.value)
        #expect(!form.acceptsTaps)
    }
}
