import CoreDomain
import CoreTesting
import Observation
import Testing

@testable import FeatureSettings

/// The row "Con qué pagas" in `docs/product/settings.md`, "What the person sees" and its worked examples.
@Suite(.timeLimit(.minutes(1)))
struct SettingsAccountsTests {
    private let fixture: AccountsFixture

    init() throws {
        fixture = try AccountsFixture()
    }

    @Test("before it is read the row has no second line")
    func startsWithNoSecondLine() {
        #expect(SettingsModel(accounts: fixture.makeRepository()).accounts.secondLine == nil)
    }

    @Test("the row names the Accounts in the order they were created")
    func namesAccounts() async {
        let model = SettingsModel(accounts: fixture.makeRepository())
        let reading = Task { await model.observe() }
        defer { reading.cancel() }

        await model.wait { $0.accounts != .waiting }

        #expect(model.accounts.secondLine == "Efectivo, Yape y BCP")
    }

    @Test("an Account added on the page behind is in the row")
    func followsWrite() async throws {
        let accounts = fixture.makeRepository()
        let model = SettingsModel(accounts: accounts)
        let reading = Task { await model.observe() }
        defer { reading.cancel() }
        await model.wait { $0.accounts != .waiting }

        _ = try await accounts.add(name: "Plin", type: .wallet)
        await model.wait { $0.accounts.secondLine != "Efectivo, Yape y BCP" }

        #expect(model.accounts.secondLine == "Efectivo, Yape y 2 más")
    }

    @Test("with no Account the row says so")
    func saysNone() async {
        let model = SettingsModel(accounts: InMemoryAccountRepository(accounts: []))
        let reading = Task { await model.observe() }
        defer { reading.cancel() }

        await model.wait { $0.accounts != .waiting }

        #expect(model.accounts.secondLine == "Todavía no tienes ninguna")
    }

    @Test("a first read that fails is said in the row")
    func saysFailure() async {
        let model = SettingsModel(accounts: fixture.makeRepository(readFailure: .storageFailure))

        await model.observe()

        #expect(model.accounts.secondLine == "No pudimos leer con qué pagas")
    }

    @Test("a later read that fails leaves the names that were there")
    func keepsNames() async {
        let model = await makeModelThatFailedLater()

        #expect(model.accounts.secondLine == "Efectivo, Yape y BCP")
    }

    @Test("coming back reads again what failed later")
    func readsAgainOnReturn() async {
        let model = await makeModelThatFailedLater()
        let failedAttempt = model.readAttempt

        model.comeBack()

        #expect(model.readAttempt != failedAttempt)
    }

    @Test("coming back after a first read that failed shows the names")
    func showsNamesOnReturn() async {
        let accounts = fixture.makeRepository(readFailure: .storageFailure)
        let model = SettingsModel(accounts: accounts)
        await model.observe()
        let failedAttempt = model.readAttempt
        accounts.stopFailing()

        model.comeBack()
        #expect(model.readAttempt != failedAttempt)
        let reading = Task { await model.observe() }
        defer { reading.cancel() }
        await model.wait { $0.accounts != .failed }

        #expect(model.accounts.secondLine == "Efectivo, Yape y BCP")
    }

    @Test("coming back to a row that was read does not read it again")
    func keepsReadingOnReturn() async {
        let model = SettingsModel(accounts: fixture.makeRepository())
        let reading = Task { await model.observe() }
        defer { reading.cancel() }
        await model.wait { $0.accounts != .waiting }
        let attempt = model.readAttempt

        model.comeBack()

        #expect(model.readAttempt == attempt)
    }

    /// Read once, and failed after. Nobody is reading when it returns.
    private func makeModelThatFailedLater() async -> SettingsModel {
        let accounts = fixture.makeRepository()
        let model = SettingsModel(accounts: accounts)
        let reading = Task { await model.observe() }
        await model.wait { $0.accounts != .waiting }
        accounts.failReads(with: .storageFailure)
        await reading.value
        return model
    }
}

extension SettingsModel {
    fileprivate func wait(until isMet: @escaping @MainActor (SettingsModel) -> Bool) async {
        for await met in Observations({ isMet(self) }) where met {
            return
        }
    }
}
