import CoreDomain
import CoreTesting
import Testing

@testable import FeatureSettings

/// The row "Categorías" in `docs/product/settings.md`, "What the person sees" and its worked examples.
@Suite(.timeLimit(.minutes(1)))
struct SettingsCategoriesTests {
    private let fixture = CategoriesFixture()

    @Test(
        "the row says how many there are",
        arguments: [
            (.waiting, nil), (.read(15), "15 categorías"), (.read(1), "1 categoría"),
            (.read(0), "Todavía no tienes ninguna"), (.failed, "No pudimos leer tus categorías"),
        ] as [(RowReading<Int>, String?)])
    func writesCount(reading: RowReading<Int>, text: String?) {
        #expect(reading.secondLine == text)
    }

    @Test("both types are counted, and one that is deleted no longer is")
    func followsLedger() async throws {
        let categories = fixture.makeRepository()
        let model = try makeModel(categories)
        let reading = Task { await model.observe() }
        defer { reading.cancel() }
        await model.wait { $0.categories == .read(5) }

        try await categories.delete(fixture.salary.id)

        await model.wait { $0.categories == .read(4) }
    }

    @Test("Categories that cannot be read leave the row of the Accounts alone")
    func failsAlone() async throws {
        let model = try makeModel(fixture.makeRepository(readFailure: .storageFailure))
        let reading = Task { await model.observe() }
        defer { reading.cancel() }

        await model.wait { $0.categories != .waiting && $0.accounts != .waiting }

        #expect(model.categories == .failed)
        #expect(model.accounts.secondLine == "Efectivo")
    }

    @Test("a later read that fails leaves the count, and coming back reads again though the Accounts were read")
    func readsAgainOnReturn() async throws {
        let categories = fixture.makeRepository()
        let accounts = InMemoryAccountRepository(accounts: [cash])
        let model = try LimitsFixture().makeModel(accounts: accounts, categories: categories)
        let reading = Task { await model.observe() }
        defer { reading.cancel() }
        await model.wait { $0.categories == .read(5) && $0.accounts != .waiting }
        let attempt = model.readAttempt

        categories.failReads(with: .storageFailure)
        await model.wait { $0.hasFailedRead }
        _ = try await accounts.add(name: "Yape", type: .wallet)
        await model.wait { $0.accounts.secondLine == "Efectivo y Yape" }
        #expect(model.categories == .read(5))
        model.comeBack()

        #expect(model.readAttempt != attempt)
    }

    private var cash: Account {
        Account(id: AccountID("cash"), name: "Efectivo", type: .cash)
    }

    private func makeModel(_ categories: InMemoryCategoryRepository) throws -> SettingsModel {
        try LimitsFixture().makeModel(
            accounts: InMemoryAccountRepository(accounts: [cash]), categories: categories)
    }
}
