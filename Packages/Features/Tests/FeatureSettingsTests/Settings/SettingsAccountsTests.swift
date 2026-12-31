import CoreDomain
import CoreTesting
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
    func startsWithNoSecondLine() throws {
        #expect(try makeModel(fixture.makeRepository()).accounts.secondLine == nil)
    }

    @Test("the row names the Accounts in the order they were created")
    func namesAccounts() async throws {
        let model = try makeModel(fixture.makeRepository())
        let reading = Task { await model.observe() }
        defer { reading.cancel() }

        await model.wait { $0.accounts != .waiting }

        #expect(model.accounts.secondLine == "Efectivo, Yape y BCP")
    }

    @Test("an Account added on the page behind is in the row")
    func followsWrite() async throws {
        let accounts = fixture.makeRepository()
        let model = try makeModel(accounts)
        let reading = Task { await model.observe() }
        defer { reading.cancel() }
        await model.wait { $0.accounts != .waiting }

        _ = try await accounts.add(name: "Plin", type: .wallet)
        await model.wait { $0.accounts.secondLine != "Efectivo, Yape y BCP" }

        #expect(model.accounts.secondLine == "Efectivo, Yape y 2 más")
    }

    @Test("with no Account the row says so")
    func saysNone() async throws {
        let model = try makeModel(InMemoryAccountRepository(accounts: []))
        let reading = Task { await model.observe() }
        defer { reading.cancel() }

        await model.wait { $0.accounts != .waiting }

        #expect(model.accounts.secondLine == "Todavía no tienes ninguna")
    }

    @Test("a first read that fails is said in the row")
    func saysFailure() async throws {
        let model = try makeModel(fixture.makeRepository(readFailure: .storageFailure))
        let reading = Task { await model.observe() }
        defer { reading.cancel() }

        await model.wait { $0.accounts != .waiting }

        #expect(model.accounts.secondLine == "No pudimos leer con qué pagas")
    }

    @Test("a later read that fails leaves the names that were there")
    func keepsNames() async throws {
        let model = try await makeModelThatFailedLater()

        #expect(model.accounts.secondLine == "Efectivo, Yape y BCP")
    }

    @Test("coming back reads again what failed later")
    func readsAgainOnReturn() async throws {
        let model = try await makeModelThatFailedLater()
        let failedAttempt = model.readAttempt

        model.comeBack()

        #expect(model.readAttempt != failedAttempt)
    }

    @Test("coming back after a first read that failed shows the names")
    func showsNamesOnReturn() async throws {
        let accounts = fixture.makeRepository(readFailure: .storageFailure)
        let model = try makeModel(accounts)
        let firstReading = Task { await model.observe() }
        await model.wait { $0.accounts != .waiting }
        firstReading.cancel()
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
    func keepsReadingOnReturn() async throws {
        let model = try makeModel(fixture.makeRepository())
        let reading = Task { await model.observe() }
        defer { reading.cancel() }
        await model.wait { $0.accounts != .waiting }
        let attempt = model.readAttempt

        model.comeBack()

        #expect(model.readAttempt == attempt)
    }

    private func makeModel(_ accounts: InMemoryAccountRepository) throws -> SettingsModel {
        try LimitsFixture().makeModel(accounts: accounts, categories: CategoriesFixture().makeRepository())
    }

    /// Read once, and failed after. Nobody is reading when it returns.
    private func makeModelThatFailedLater() async throws -> SettingsModel {
        let accounts = fixture.makeRepository()
        let model = try makeModel(accounts)
        let reading = Task { await model.observe() }
        await model.wait { $0.accounts != .waiting }
        accounts.failReads(with: .storageFailure)
        await model.wait { $0.hasFailedRead }
        reading.cancel()
        await reading.value
        return model
    }
}
