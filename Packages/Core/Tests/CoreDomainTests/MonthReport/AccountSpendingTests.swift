import CoreDomain
import Testing

/// "Con qué pagaste".
struct AccountSpendingTests {
    @Test("an Account counts its Spends and not its Incomes")
    func countsOnlySpends() throws {
        var stored = ReportFixture()
        try stored.spend(100, "2026-12-01", with: ReportFixture.yape)
        try stored.spend(200, "2026-12-02", with: ReportFixture.yape)
        try stored.income(5_000, "2026-12-03", with: ReportFixture.yape)

        let accounts = try stored.report().accounts

        #expect(accounts.map(\.account.name) == ["Yape"])
        #expect(accounts.map(\.movements) == [2])
        #expect(accounts.map(\.spend.cents) == [300])
    }

    @Test("the largest first")
    func ordersByAmount() throws {
        var stored = ReportFixture()
        try stored.spend(100, "2026-12-01", with: ReportFixture.cash)
        try stored.spend(200, "2026-12-02", with: ReportFixture.yape)

        #expect(try stored.report().accounts.map(\.account.name) == ["Yape", "Efectivo"])
    }

    @Test("on the same Amount, by name ignoring case and accents, then by id")
    func ordersTiesByNameThenID() throws {
        var stored = ReportFixture()
        let second = Account(id: AccountID("b"), name: "ahorros", type: .bank)
        let first = Account(id: AccountID("a"), name: "Ahórros", type: .bank)
        let later = Account(id: AccountID("0"), name: "BCP", type: .bank)
        stored.accounts = [later, second, first]
        for account in stored.accounts {
            try stored.spend(100, "2026-12-01", with: account)
        }

        #expect(try stored.report().accounts.map(\.account.id.rawValue) == ["a", "b", "0"])
    }

    @Test("a deleted Account with Spends keeps its name and is marked")
    func marksDeletedAccount() throws {
        var stored = ReportFixture()
        stored.deletedAccountIDs = [ReportFixture.yape.id]
        try stored.spend(200, "2026-12-01", with: ReportFixture.yape)
        try stored.spend(100, "2026-12-01", with: ReportFixture.cash)

        let accounts = try stored.report().accounts

        #expect(accounts.map(\.account.name) == ["Yape", "Efectivo"])
        #expect(accounts.map(\.isDeleted) == [true, false])
    }
}
