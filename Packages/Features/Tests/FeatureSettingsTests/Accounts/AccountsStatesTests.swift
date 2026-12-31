import CoreDomain
import CoreTesting
import Testing

@testable import FeatureSettings

/// The table of states of "Con qué pagas" in `docs/product/accounts.md`.
@Suite(.timeLimit(.minutes(1)))
struct AccountsStatesTests {
    private let fixture: AccountsFixture

    init() throws {
        fixture = try AccountsFixture()
    }

    @Test("before anything is read the page is loading")
    func startsLoading() {
        #expect(AccountsModel(accounts: fixture.makeRepository()).phase == .loading)
    }

    @Test("each Account has its count of Movements, in the order they were created")
    func listsAccounts() async {
        let model = AccountsModel(accounts: fixture.makeRepository())
        let reading = Task { await model.observe() }
        defer { reading.cancel() }

        await model.wait { $0.contents != nil }

        #expect(
            model.contents?.listed == [
                CountedAccount(account: fixture.cash, movements: 141),
                CountedAccount(account: fixture.yape, movements: 214),
                CountedAccount(account: fixture.bcp, movements: 0),
            ])
    }

    @Test("only the suggestions that are missing are offered")
    func offersMissingSuggestions() async {
        let model = AccountsModel(accounts: fixture.makeRepository())
        let reading = Task { await model.observe() }
        defer { reading.cancel() }

        await model.wait { $0.contents != nil }

        #expect(model.contents?.suggestedNames == ["Plin", "Tarjeta de crédito", "Interbank", "BBVA", "Scotiabank"])
    }

    @Test("a first read that fails shows no Accounts")
    func failsWithNothingOnScreen() async {
        let model = AccountsModel(accounts: fixture.makeRepository(readFailure: .storageFailure))

        await model.observe()

        #expect(model.phase == .failed)
    }

    @Test("a later read that fails keeps the rows, as outdated")
    func keepsRowsOnLaterFailure() async {
        let model = await makeModelThatFailedLater(fixture.makeRepository())

        #expect(model.contents?.listedNames == ["Efectivo", "Yape", "BCP"])
        #expect(model.isOutdated)
    }

    @Test("a later read that fails with no Account says that they could not be read")
    func failsAfterNoAccounts() async {
        let model = await makeModelThatFailedLater(InMemoryAccountRepository(accounts: []))

        #expect(model.phase == .failed)
    }

    @Test("reading again with nothing on screen goes back to loading")
    func loadsAgain() async {
        let model = AccountsModel(accounts: fixture.makeRepository(readFailure: .storageFailure))
        await model.observe()
        let failedAttempt = model.readAttempt

        model.readAgain()

        #expect(model.phase == .loading)
        #expect(model.readAttempt != failedAttempt)
    }

    @Test("coming back after a failure keeps the rows, outdated, until the answer comes")
    func readsAgainOnReturn() async {
        let model = await makeModelThatFailedLater(fixture.makeRepository())
        let failedAttempt = model.readAttempt

        model.comeBack()
        #expect(model.readAttempt != failedAttempt)
        #expect(model.isOutdated)

        let reading = Task { await model.observe() }
        defer { reading.cancel() }
        await model.wait { !$0.isOutdated }
        #expect(model.contents?.listedNames == ["Efectivo", "Yape", "BCP"])
    }

    @Test("coming back to rows that were read does not read them again")
    func keepsReadingOnReturn() async {
        let model = AccountsModel(accounts: fixture.makeRepository())
        let reading = Task { await model.observe() }
        defer { reading.cancel() }
        await model.wait { $0.contents != nil }
        let attempt = model.readAttempt

        model.comeBack()

        #expect(model.readAttempt == attempt)
    }

    /// Read once, and failed after. Nobody is reading when it returns.
    private func makeModelThatFailedLater(_ accounts: InMemoryAccountRepository) async -> AccountsModel {
        let model = AccountsModel(accounts: accounts)
        let reading = Task { await model.observe() }
        await model.wait { $0.contents != nil }
        accounts.failReads(with: .storageFailure)
        await reading.value
        return model
    }
}
