import CoreDomain
import CoreTesting
import Foundation
import GRDB
import Testing

@testable import CoreDatabase

/// How an Account is added, changed and deleted. `docs/product/accounts.md`, "What is stored".
struct GRDBAccountWriteTests {
    private let directory: TemporaryDirectory
    private let database: AppDatabase
    private let clock: MovableClock
    private let repository: GRDBAccountRepository

    init() throws {
        directory = try TemporaryDirectory()
        database = try AppDatabase.open(at: directory.databaseURL)
        clock = try MovableClock("2026-12-28T18:45:00Z")
        repository = GRDBAccountRepository(database: database, clock: clock)
    }

    @Test("an added Account is a row in soles, with its name trimmed and both times")
    func addsARow() async throws {
        let added = try await repository.add(name: "  Caja Arequipa ", type: .bank)

        #expect(added.name == "Caja Arequipa")
        let now = clock.now.epochMilliseconds
        #expect(try await row(added.id) == "Caja Arequipa|Bank|PEN|\(now)|\(now)|-")
    }

    @Test("two adds with the same name at once leave one")
    func addsOneOfTwoAlike() async throws {
        async let first = added("Plin")
        async let second = added("Plin")

        let results = await [first, second]

        #expect(results.filter { $0 == nil }.count == 1)
        #expect(results.compactMap(\.self) == [.accountNameTaken])
        #expect(try await lines("SELECT name FROM accounts WHERE name = 'Plin'") == ["Plin"])
    }

    @Test("a deleted name is free again, and makes a new Account")
    func reusesADeletedName() async throws {
        let old = try await repository.add(name: "BCP", type: .bank)
        try await repository.delete(old.id)

        let new = try await repository.add(name: "BCP", type: .bank)

        #expect(new.id != old.id)
    }

    @Test("a change writes the name, the type and updatedAt")
    func changesARow() async throws {
        let bank = try await repository.add(name: "BCP", type: .bank)
        let createdAt = clock.now.epochMilliseconds
        try clock.move(to: "2026-12-29T10:00:00Z")

        try await repository.edit(bank.id, name: " BBVA ", type: .creditCard)

        let now = clock.now.epochMilliseconds
        #expect(try await row(bank.id) == "BBVA|CreditCard|PEN|\(createdAt)|\(now)|-")
    }

    @Test("a change to the name of another Account writes nothing")
    func refusesATakenName() async throws {
        let bank = try await repository.add(name: "BCP", type: .bank)
        let before = try await everything()

        await #expect(throws: DomainError.accountNameTaken) {
            try await repository.edit(bank.id, name: "efectivo", type: .bank)
        }
        #expect(try await everything() == before)
    }

    @Test("with two Accounts named alike by a copy, only the type of one can change")
    func changesTheTypeOfATwin() async throws {
        try await execute(
            """
            INSERT INTO accounts (accountId, name, type, currency, createdAt, updatedAt) VALUES
            ('one', 'Yape', 'Wallet', 'PEN', 1, 1), ('two', 'Yape', 'Wallet', 'PEN', 2, 2)
            """)

        try await repository.edit(AccountID("two"), name: "Yape", type: .bank)

        #expect(try await lines("SELECT type FROM accounts WHERE accountId = 'two'") == ["Bank"])
    }

    @Test("an Account that was deleted is no longer there to change")
    func refusesAChangeToADeletedOne() async throws {
        let bank = try await repository.add(name: "BCP", type: .bank)
        try await repository.delete(bank.id)

        await #expect(throws: DomainError.accountGone) {
            try await repository.edit(bank.id, name: "BBVA", type: .bank)
        }
    }

    @Test("a delete marks the row with one time in deletedAt and updatedAt")
    func marksTheRow() async throws {
        let bank = try await repository.add(name: "BCP", type: .bank)
        let createdAt = clock.now.epochMilliseconds
        try clock.move(to: "2026-12-29T10:00:00Z")

        try await repository.delete(bank.id)

        let now = clock.now.epochMilliseconds
        #expect(try await row(bank.id) == "BCP|Bank|PEN|\(createdAt)|\(now)|\(now)")
    }

    @Test("deleting the only Account writes nothing")
    func keepsTheOnlyOne() async throws {
        let before = try await everything()

        await #expect(throws: DomainError.onlyAccount) { try await repository.delete(.seededCash) }
        #expect(try await everything() == before)
    }

    @Test("deleting an Account with a live Movement writes nothing")
    func keepsOneInUse() async throws {
        let bank = try await repository.add(name: "BCP", type: .bank)
        try await storeMovement(of: bank.id, deletedAt: nil)
        let before = try await everything()

        await #expect(throws: DomainError.accountInUse(movements: 1)) { try await repository.delete(bank.id) }
        #expect(try await everything() == before)
    }

    @Test("a deleted Movement, a Loan and a Payment do not stop a delete")
    func ignoresWhatDoesNotNameIt() async throws {
        let bank = try await repository.add(name: "BCP", type: .bank)
        try await storeMovement(of: bank.id, deletedAt: 5)
        try await execute(
            """
            INSERT INTO loans (loanId, direction, personName, personKey, principal, totalDue, lentAt, createdAt,
                updatedAt) VALUES ('loan', 'Lent', 'Ana', 'ana', 100, 100, '2026-12-01T10:00:00', 1, 1);
            INSERT INTO loan_payments (paymentId, loanId, amount, method, paidAt, createdAt, updatedAt)
            VALUES ('payment', 'loan', 50, 'Cash', '2026-12-02T10:00:00', 1, 1)
            """)

        try await repository.delete(bank.id)

        #expect(try await lines("SELECT accountId FROM accounts WHERE deletedAt IS NOT NULL") == [bank.id.rawValue])
    }

    @Test("deleting an Account that is already deleted writes nothing and says nothing")
    func deletesOnce() async throws {
        let bank = try await repository.add(name: "BCP", type: .bank)
        try await repository.delete(bank.id)
        let before = try await everything()
        try clock.move(to: "2026-12-30T10:00:00Z")

        try await repository.delete(bank.id)

        #expect(try await everything() == before)
    }

    @Test("each write moves the version of the ledger")
    func movesTheVersion() async throws {
        var versions = [try await version()]
        let bank = try await repository.add(name: "BCP", type: .bank)
        versions.append(try await version())
        try clock.move(to: "2026-12-29T10:00:00Z")
        try await repository.edit(bank.id, name: "BBVA", type: .bank)
        versions.append(try await version())
        try clock.move(to: "2026-12-30T10:00:00Z")
        try await repository.delete(bank.id)
        versions.append(try await version())

        #expect(Set(versions.map { "\($0)" }).count == 4)
    }

    @Test("each Account is read with its live Movements, oldest first and then by id", .timeLimit(.minutes(1)))
    func countsMovements() async throws {
        try await execute(
            """
            INSERT INTO accounts (accountId, name, type, currency, createdAt, updatedAt) VALUES
            ('z', 'Yape', 'Wallet', 'PEN', 1800000000000, 1), ('a', 'BCP', 'Bank', 'PEN', 1800000000000, 1)
            """)
        try await storeMovement(of: AccountID("z"), deletedAt: nil)
        try await storeMovement(of: AccountID("z"), deletedAt: nil, type: "Income", on: "2025-01-01T10:00:00")
        try await storeMovement(of: AccountID("z"), deletedAt: 5)

        var iterator = repository.countedAccounts.makeAsyncIterator()
        let counted = try #require(try await iterator.next(isolation: #isolation))

        #expect(counted.map(\.account.name) == ["Efectivo", "BCP", "Yape"])
        #expect(counted.map(\.movements) == [0, 0, 2])
    }

    /// The refusal of an add, nil when it was stored.
    private func added(_ name: String) async -> DomainError? {
        do {
            _ = try await repository.add(name: name, type: .wallet)
            return nil
        } catch {
            return error
        }
    }

    private func storeMovement(
        of account: AccountID, deletedAt: Int64?, type: String = "Spend", on occurredAt: String = "2026-12-01T10:00:00"
    ) async throws {
        try await database.writer.write { db in
            try db.execute(
                sql: """
                    INSERT INTO transactions (transactionId, type, amount, occurredAt, accountId, createdAt, updatedAt,
                        deletedAt) VALUES (?, ?, 100, ?, ?, 1, 1, ?)
                    """,
                arguments: [UUID().uuidString, type, occurredAt, account.rawValue, deletedAt])
        }
    }

    private func row(_ id: AccountID) async throws -> String? {
        try await database.writer.read { db in
            try String.fetchOne(
                db,
                sql: """
                    SELECT name || '|' || type || '|' || currency || '|' || createdAt || '|' || updatedAt || '|'
                        || IFNULL(deletedAt, '-') FROM accounts WHERE accountId = ?
                    """,
                arguments: [id.rawValue])
        }
    }

    private func everything() async throws -> [String] {
        try await database.writer.read { db in
            try Row.fetchAll(db, sql: "SELECT * FROM accounts ORDER BY accountId").map(\.description)
        }
    }

    private func version() async throws -> LedgerVersion {
        try await database.writer.read { db in try LedgerVersion(reading: db) }
    }

    private func lines(_ sql: String) async throws -> [String] {
        try await database.writer.read { db in try String.fetchAll(db, sql: sql) }
    }

    private func execute(_ sql: String) async throws {
        try await database.writer.write { db in try db.execute(sql: sql) }
    }
}
