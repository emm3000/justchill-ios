import CoreDomain
import CoreTesting
import Foundation
import GRDB
import Synchronization
import Testing

@testable import CoreDatabase

/// `docs/product/copies.md`, "What a Restore writes" and its worked examples. The copy is the example file.
struct GRDBRestoreTests {
    private static let seededAt: Int64 = 1_790_035_200_000

    private let directory: TemporaryDirectory
    private let database: AppDatabase
    private let tables: LedgerTables
    private let repository: GRDBSnapshotRepository
    private let now: Int64
    private var copy: EditableLedger

    init() async throws {
        directory = try TemporaryDirectory()
        database = try AppDatabase.open(at: directory.databaseURL)
        tables = LedgerTables(database: database)
        let clock = try FixedClock("2026-12-28T18:45:00Z")
        repository = GRDBSnapshotRepository(database: database, clock: clock)
        now = clock.now.epochMilliseconds
        copy = try EditableLedger.example()
    }

    @Test("the example file lands on a new phone with the counts of its document")
    func countsWhatLanded() async throws {
        let landed = try await repository.restore(copy.ledger, replacing: .seeded)

        #expect(
            landed
                == LedgerCounts(accounts: 2, categories: 3, movements: 5, loans: 2, payments: 3, monthlyLimits: 3))
    }

    @Test(
        "there and back gives the same rows in the same order, on a new phone and on one in use",
        arguments: [false, true])
    func thereAndBack(isInUse: Bool) async throws {
        if isInUse {
            try await tables.storePhoneInUse()
            // Stored before the seed, it would keep a place that is not the one it has in the file.
            try await tables.execute(
                "UPDATE categories SET createdAt = \(Self.seededAt + 100) WHERE categoryId = 'cat-mascotas'")
        }

        try await restore()

        #expect(try await repository.ledger() == copy.ledger)
    }

    @Test("a new install brought back over itself is still untouched")
    func seedOverItself() async throws {
        let seed = try await repository.ledger()

        _ = try await repository.restore(seed, replacing: seed)

        #expect(try await repository.ledger().isUntouched)
        #expect(try await repository.ledger() == .seeded)
    }

    @Test("on a new phone, what was stored keeps its createdAt, and what was not follows the order of the file")
    func datesNewRows() async throws {
        try await restore()

        let times = "createdAt, updatedAt, deletedAt"
        let cash = Ledger.seeded.accounts[0].id.rawValue
        #expect(try await tables.row(times, of: cash, in: "accounts") == [Self.seededAt, now, nil])
        #expect(try await tables.row(times, of: "acc-yape", in: "accounts") == [now + 1, now + 1, nil])
        let salary = CategoryID.seededSalary.rawValue
        #expect(try await tables.row(times, of: salary, in: "categories") == [Self.seededAt + 11, now, nil])
        #expect(try await tables.row(times, of: "cat-mascotas", in: "categories") == [now + 2, now + 2, nil])
    }

    @Test("the seeded Categories that are not in the file are deleted, at that instant")
    func deletesOtherSeededCategories() async throws {
        try await restore()

        let deleted = try await tables.ids(in: "categories", where: "deletedAt = \(now) AND updatedAt = \(now)")
        #expect(deleted.count == 13)
        #expect(try await tables.ids(in: "categories", where: "deletedAt IS NULL").count == 3)
    }

    @Test("isDefault becomes 0 in the Categories that land")
    func clearsIsDefault() async throws {
        try await restore()

        #expect(try await tables.ids(in: "categories", where: "deletedAt IS NULL AND isDefault <> 0").isEmpty)
    }

    @Test("every new Movement has the same createdAt, also when the clock moves meanwhile")
    func movementsShareTheInstant() async throws {
        let ticking = GRDBSnapshotRepository(database: database, clock: TickingClock())

        _ = try await ticking.restore(copy.ledger, replacing: .seeded)

        let instants = try await database.writer.read { db in
            try Int64.fetchSet(db, sql: "SELECT createdAt FROM transactions UNION SELECT updatedAt FROM transactions")
        }
        #expect(instants == [1000])
    }

    @Test("no row of any table is removed")
    func removesNothing() async throws {
        try await tables.storePhoneInUse()
        var before: [String: Set<String>] = [:]
        for table in LedgerTables.ids.keys { before[table] = try await tables.ids(in: table) }

        try await restore()

        let added = [
            "accounts": 1, "categories": 0, "transactions": 3, "loans": 1, "loan_payments": 2, "monthly_limits": 1,
        ]
        for (table, ids) in before {
            let after = try await tables.ids(in: table)
            #expect(after.isSuperset(of: ids), "\(table)")
            #expect(after.count == ids.count + (added[table] ?? 0), "\(table)")
        }
    }

    @Test("a row stored with other content takes every field of the file")
    func replacesStoredRows() async throws {
        try await tables.storePhoneInUse()

        try await restore()

        #expect(
            try await tables.row(
                "type, amount, description, occurredAt, categoryId, accountId, createdAt, updatedAt, deletedAt",
                of: "mov-1", in: "transactions") == [
                    "Spend", 125_050, "Cena de la oficina", "2026-11-27T20:00:00",
                    Ledger.seeded.categories[0].id.rawValue,
                    Ledger.seeded.accounts[0].id.rawValue, 1, now, nil,
                ])
        #expect(
            try await tables.row(
                "direction, personName, personKey, principal, interestBps, totalDue, note, lentAt, createdAt, updatedAt",
                of: "loan-rosa", in: "loans") == [
                    "Lent", "Rosa", "rosa", 30_000, 1_000, 33_000, "Pasaje", "2026-10-05T10:30:00", 1, now,
                ])
        #expect(
            try await tables.row(
                "loanId, amount, method, paidAt, note, createdAt, updatedAt", of: "pay-1", in: "loan_payments") == [
                    "loan-rosa", 5_000, "Cash", "2026-11-05T17:45:00", "", 1, now,
                ])
        #expect(
            try await tables.row("amount, createdAt, updatedAt", of: "2026-11", in: "monthly_limits") == [nil, 1, now])
    }

    @Test("a row stored as deleted comes back, and keeps its createdAt")
    func revivesDeletedRow() async throws {
        try await tables.storePhoneInUse()

        try await restore()

        #expect(
            try await tables.row("amount, createdAt, updatedAt, deletedAt", of: "mov-3", in: "transactions")
                == [1_850, 2, now, nil])
    }

    @Test("a row deleted before the Restore keeps the time it was deleted")
    mutating func keepsEarlierDeletion() async throws {
        try await tables.storePhoneInUse()
        copy.removeMovements("mov-3")

        try await restore()

        #expect(try await tables.row("deletedAt", of: "mov-3", in: "transactions") == [3])
    }

    /// `mov-1` and `mov-3` name Mascotas as an Income. Without them in the file, both stay deleted.
    @Test("a Category stored with the other type changes it, and the stored Movements that named it lose it")
    mutating func changesTheTypeOfACategory() async throws {
        try await tables.storePhoneInUse()
        copy.removeMovements("mov-1", "mov-3")

        try await restore()

        #expect(
            try await tables.row("categoryType, createdAt, deletedAt", of: "cat-mascotas", in: "categories")
                == ["Spend", 2, nil])
        for id in ["mov-1", "mov-3"] {
            #expect(
                try await tables.row("type, categoryId, updatedAt", of: id, in: "transactions") == ["Income", nil, now])
        }
        #expect(
            try await tables.row("categoryId", of: "mov-6", in: "transactions") == ["cat-gato"],
            "a deleted Movement of another Category keeps it")
    }

    @Test("a deleted Movement keeps its Category when that one lands with the same type")
    func keepsTheCategoryOfADeletedMovement() async throws {
        try await tables.storePhoneInUse()
        let food = Ledger.seeded.categories[0].id.rawValue
        try await tables.execute("UPDATE transactions SET categoryId = '\(food)' WHERE transactionId = 'mov-6'")

        try await restore()

        #expect(
            try await tables.row("categoryId, deletedAt", of: "mov-6", in: "transactions") == [food, now])
    }

    @Test("an empty list empties its table and no other", arguments: ["loans", "monthly_limits", "accounts"])
    mutating func emptyList(table: String) async throws {
        try await tables.storePhoneInUse()
        switch table {
        case "loans": (copy.loans, copy.payments) = ([], [])
        case "monthly_limits": copy.monthlyLimits = []
        default: (copy.accounts, copy.movements) = ([], [])
        }

        try await restore()

        #expect(try await tables.ids(in: table, where: "deletedAt IS NULL").isEmpty)
        #expect(try await repository.ledger().counts == copy.ledger.counts)
        #expect(try await tables.ids(in: "categories", where: "deletedAt IS NULL").count == 3)
    }

    /// `ñ` as one scalar, and as `n` followed by U+0303.
    @Test("two ids that look alike are two rows")
    mutating func idsThatLookAlike() async throws {
        for id in ["ba\u{F1}o", "ban\u{303}o"] {
            copy.accounts.append(Account(id: AccountID(id), name: "Baño", type: .cash))
        }

        let landed = try await repository.restore(copy.ledger, replacing: .seeded)

        #expect(landed.accounts == 4)
        #expect(try await repository.ledger() == copy.ledger)
    }

    @Test("a delete made before a Restore cannot be undone after it")
    func endsAnUndo() async throws {
        try await tables.storePhoneInUse()
        let loans = GRDBLoanRepository(
            database: database, clock: try FixedClock("2026-12-28T18:44:00Z"), timeZone: .gmt)
        let deleted = try await loans.delete(LoanID("loan-carla"))

        try await restore()

        await #expect(throws: DomainError.changedSinceShown) { try await loans.undoDeleting(deleted) }
    }

    private func restore() async throws {
        _ = try await repository.restore(copy.ledger, replacing: repository.ledger())
    }
}

/// Each time it is asked, one second later than the last.
private final class TickingClock: WallClock {
    private let seconds = Mutex(0.0)

    var now: Date {
        seconds.withLock {
            $0 += 1
            return Date(timeIntervalSince1970: $0)
        }
    }
}
