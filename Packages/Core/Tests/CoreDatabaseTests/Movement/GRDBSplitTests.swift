import CoreDomain
import CoreTesting
import Foundation
import GRDB
import Testing

@testable import CoreDatabase

/// A Split over a real ledger. `docs/product/split.md`, "What is stored".
@Suite(.timeLimit(.minutes(1)))
struct GRDBSplitTests {
    private static let savedAt: Int64 = 1_798_400_000_000
    private static let splitAt: Int64 = 1_798_400_300_000

    private let today: Day
    private let lunch: Movement
    private let directory: TemporaryDirectory
    private let tables: LedgerTables
    private let loanTables: LoanTables
    /// The clock of the Split, later than that of the first save.
    private let repository: GRDBMovementRepository

    init() async throws {
        today = try .fixture("2026-12-28")
        lunch = Movement(
            id: MovementID("lunch"), type: .spend, amount: try Amount(cents: 8_000), description: "Almuerzo",
            occurredAt: try .fixture("2026-12-20 13:45:00"), accountID: .seededCash, categoryID: .seededGroceries)
        directory = try TemporaryDirectory()
        let database = try AppDatabase.open(at: directory.databaseURL)
        tables = LedgerTables(database: database)
        loanTables = LoanTables(database: database)
        repository = GRDBMovementRepository(
            database: database, clock: FixedClock(now: Date(epochMilliseconds: Self.splitAt)))
        try await GRDBMovementRepository(
            database: database, clock: FixedClock(now: Date(epochMilliseconds: Self.savedAt))
        ).add(lunch)
    }

    @Test("a Split writes the user's Share and updatedAt in the Spend, and no other column")
    func writesOwnShare() async throws {
        let columns = "type, description, occurredAt, categoryId, accountId, createdAt, deletedAt"
        let before = try await tables.row(columns, of: "lunch", in: "transactions")

        _ = try await repository.split(lunch, into: friends(), today: today)

        #expect(try await tables.row(columns, of: "lunch", in: "transactions") == before)
        #expect(
            try await tables.row("amount, updatedAt", of: "lunch", in: "transactions") == [2_000, Self.splitAt])
    }

    @Test("a Split writes one Loan for each other Person, with an id of its own")
    func writesLoans() async throws {
        let split = try await repository.split(lunch, into: friends(), today: today)

        let rows = try await loanTables.lines(
            """
            SELECT direction || '|' || personName || '|' || personKey || '|' || principal || '|' || interestBps
                || '|' || totalDue || '|' || note || '|' || lentAt || '|' || createdAt || '|' || updatedAt
            FROM loans WHERE deletedAt IS NULL ORDER BY personKey
            """)
        #expect(
            rows == [
                "Lent|Ana|ana|2000|0|2000|Almuerzo|2026-12-20T13:45:00|\(Self.splitAt)|\(Self.splitAt)",
                "Lent|Beto|beto|2000|0|2000|Almuerzo|2026-12-20T13:45:00|\(Self.splitAt)|\(Self.splitAt)",
                "Lent|Caro|caro|2000|0|2000|Almuerzo|2026-12-20T13:45:00|\(Self.splitAt)|\(Self.splitAt)",
            ])
        #expect(split.whole == lunch)
        #expect(split.owed.cents == 6_000)
    }

    @Test("the Month's Spend goes down by what the others owe")
    func lowersMonthSpend() async throws {
        _ = try await repository.split(lunch, into: friends(), today: today)

        var ledgers = repository.ledger(for: today.month).makeAsyncIterator()
        let december = try #require(try await ledgers.next(isolation: #isolation))
        #expect(december.listed.map(\.movement.amount.cents) == [2_000])
    }

    @Test("with no note, the Loans take the name of the Category")
    func namesLoansByCategory() async throws {
        try await tables.execute("UPDATE transactions SET description = ' '")

        _ = try await repository.split(withNote(" "), into: [.fixture("Ana")], today: today)

        #expect(try await loanTables.lines("SELECT note FROM loans") == ["Mercado"])
    }

    @Test("with no note and a deleted Category, the Loans say that the Spend was shared")
    func namesLoansWithoutCategory() async throws {
        try await tables.execute("UPDATE transactions SET description = ''")
        try await tables.execute("UPDATE categories SET deletedAt = 1")

        _ = try await repository.split(withNote(""), into: [.fixture("Ana")], today: today)

        #expect(try await loanTables.lines("SELECT note FROM loans") == ["Gasto compartido"])
    }

    @Test("a Person already known is stored with the name they are shown with")
    func storesKnownName() async throws {
        try await loanTables.store(AnaLoans.both())

        _ = try await repository.split(lunch, into: [.fixture("ana torres")], today: today)

        #expect(
            try await loanTables.lines("SELECT personName FROM loans WHERE createdAt = \(Self.splitAt)")
                == ["Ana Torres"])
    }

    @Test("a Spend that was deleted writes nothing")
    func refusesDeleted() async throws {
        try await tables.execute("UPDATE transactions SET deletedAt = 5, updatedAt = 5")

        try await expectNothingWritten(throwing: .movementNotFound)
    }

    @Test(
        "a Spend that changed in any field writes nothing",
        arguments: [
            "type = 'Income', categoryId = NULL", "amount = 9000", "description = 'Cena'",
            "occurredAt = '2026-12-20T13:45:01'", "categoryId = NULL", "accountId = 'yape'",
        ])
    func refusesChanged(change: String) async throws {
        try await tables.execute(
            "INSERT INTO accounts (accountId, name, updatedAt, createdAt) VALUES ('yape', 'Yape', 1, 1)")
        try await tables.execute("UPDATE transactions SET \(change)")

        try await expectNothingWritten(throwing: .changedSinceShown)
    }

    @Test("the same Split sent twice is written once")
    func writesOnce() async throws {
        _ = try await repository.split(lunch, into: friends(), today: today)

        try await expectNothingWritten(throwing: .changedSinceShown)
        #expect(try await loanTables.liveIDs().count == 3)
    }

    @Test("the same Split sent twice at once is written once")
    func writesOnceAtOnce() async throws {
        async let first = try? repository.split(lunch, into: friends(), today: today)
        async let second = try? repository.split(lunch, into: friends(), today: today)

        let written = await [first, second].compactMap(\.self)
        #expect(written.count == 1)
        #expect(try await loanTables.liveIDs().count == 3)
    }

    @Test(
        "a write that fails leaves the Spend and the Loans as they were",
        arguments: [
            ("UPDATE", "transactions", "1"), ("INSERT", "loans", "NEW.personKey = 'ana'"),
            ("INSERT", "loans", "NEW.personKey = 'beto'"), ("INSERT", "loans", "NEW.personKey = 'caro'"),
        ])
    func writesAllOrNothing(write: String, table: String, condition: String) async throws {
        try await loanTables.refuse(write, on: table, when: condition)

        try await expectNothingWritten(throwing: .storageFailure)
    }

    @Test("a Split that breaks a rule writes nothing")
    func refusesBrokenRule() async throws {
        try await expectNothingWritten(
            throwing: .splitRefused(.zeroOwnShare), into: [.fixture("Ana", cents: 8_000)])
        try await expectNothingWritten(throwing: .occurredAfterToday, today: .fixture("2026-12-19"))
    }

    @Test("deleting the Spend later leaves the Loans, and deleting a Loan leaves the Spend")
    func linksNothing() async throws {
        _ = try await repository.split(lunch, into: friends(), today: today)
        let loans = GRDBLoanRepository(
            database: tables.database, clock: FixedClock(now: Date(epochMilliseconds: Self.splitAt)), timeZone: .gmt)
        let loanID = try #require(try await loanTables.liveIDs().first)

        _ = try await loans.delete(LoanID(loanID))
        #expect(try await tables.row("amount, deletedAt", of: "lunch", in: "transactions") == [2_000, nil])

        _ = try await repository.delete(lunch.id)
        #expect(try await loanTables.liveIDs().count == 2)
    }

    private func friends() throws -> [SplitPerson] {
        try [.fixture("Ana"), .fixture("Beto"), .fixture("Caro")]
    }

    private func withNote(_ note: String) -> Movement {
        Movement(
            id: lunch.id, type: lunch.type, amount: lunch.amount, description: note, occurredAt: lunch.occurredAt,
            accountID: lunch.accountID, categoryID: lunch.categoryID)
    }

    /// Splits `lunch` as the page showed it.
    private func expectNothingWritten(
        throwing refusal: DomainError, into people: [SplitPerson]? = nil, today: Day? = nil,
        at location: SourceLocation = #_sourceLocation
    ) async throws {
        let before = try await tables.everything()

        await #expect(throws: refusal, sourceLocation: location) {
            try await repository.split(lunch, into: people ?? friends(), today: today ?? self.today)
        }
        #expect(try await tables.everything() == before, sourceLocation: location)
    }
}
