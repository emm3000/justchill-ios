import CoreDomain
import CoreTesting
import Foundation
import Testing

@testable import CoreDatabase

/// The top of a stored Amount. Only a damaged database holds one above it.
struct StoredAmountTests {
    private static let top: Int64 = 1_000_000_000_000
    private static let aboveTop = top + 1

    private let directory: TemporaryDirectory
    private let database: AppDatabase
    private let tables: LedgerTables

    init() throws {
        directory = try TemporaryDirectory()
        database = try AppDatabase.open(at: directory.databaseURL)
        tables = LedgerTables(database: database)
    }

    @Test("a Movement above the top is not read")
    func refusesMovement() async throws {
        try await storeMovement(Self.aboveTop)
        let repository = GRDBMovementRepository(database: database, clock: FixedClock(now: .distantPast))

        await #expect(throws: DomainError.storageFailure) {
            _ = try await first(repository.movement(MovementID("salary")))
        }
    }

    @Test("a Payment above the top is not read")
    func refusesPayment() async throws {
        try await storeLoan("loan", principal: 100, interestBasisPoints: 0, totalDue: 100)
        try await storePayment(Self.aboveTop, of: "loan")

        await #expect(throws: DomainError.storageFailure) { _ = try await first(loanRepository.ledger) }
    }

    @Test("a Loan with its Principal above the top is not read")
    func refusesPrincipal() async throws {
        try await storeLoan("loan", principal: Self.aboveTop, interestBasisPoints: 0, totalDue: 100)

        await #expect(throws: DomainError.storageFailure) { _ = try await first(loanRepository.ledger) }
    }

    @Test("a Loan with its Total due above the top is not read")
    func refusesTotalDue() async throws {
        try await storeLoan("loan", principal: 100, interestBasisPoints: 0, totalDue: Self.aboveTop)

        await #expect(throws: DomainError.storageFailure) { _ = try await first(loanRepository.ledger) }
    }

    @Test("a limit above the top is not read")
    func refusesLimit() async throws {
        try await storeLimit(Self.aboveTop)
        let repository = GRDBMonthlyLimitRepository(
            database: database, clock: FixedClock(now: .distantPast), timeZone: .gmt)
        let december = try Month(year: 2026, month: 12)

        await #expect(throws: DomainError.storageFailure) { _ = try await first(repository.limit(for: december)) }
    }

    @Test("the whole ledger is not read with one Amount above the top")
    func refusesWholeLedger() async throws {
        try await storeMovement(Self.aboveTop)
        let repository = GRDBSnapshotRepository(database: database, clock: FixedClock(now: .distantPast))

        await #expect(throws: DomainError.storageFailure) { _ = try await repository.ledger() }
    }

    @Test("the largest Amounts of a copy are read and added up")
    func readsLargestAmounts() async throws {
        try await storeMovement(Self.top)
        try await storeLimit(Self.top)
        // A copy can bring an Interest out of range. Its Total due has the same top as any Amount.
        try await storeLoan("first", principal: Self.top, interestBasisPoints: Int(Int32.max), totalDue: Self.top)
        try await storeLoan("second", principal: Self.top, interestBasisPoints: 0, totalDue: Self.top)
        try await storePayment(Self.top, of: "first")
        let repository = GRDBSnapshotRepository(database: database, clock: FixedClock(now: .distantPast))

        let ledger = try await repository.ledger()
        let ana = try await loansWithAna()

        let largest = try Amount(cents: Self.top)
        #expect(ledger.movements.map(\.amount) == [largest])
        #expect(ledger.monthlyLimits.map(\.amount) == [largest])
        #expect(ana.totalDue == (try Amount(cents: 2 * Self.top)))
        #expect(ana.balance.open == largest)
    }

    @Test("a Movement edited above the top is not written")
    func refusesMovementEdit() async throws {
        try await storeMovement(100)
        let repository = GRDBMovementRepository(database: database, clock: FixedClock(now: .distantPast))
        var change = MovementChange()
        change.amount = try Amount(cents: Self.aboveTop)
        let today = try Day(year: 2026, month: 12, day: 31)
        let before = try await tables.everything()
        let written = change

        await #expect(throws: DomainError.storageFailure) {
            try await repository.save(written, to: MovementID("salary"), today: today)
        }

        #expect(try await tables.everything() == before)
    }

    @Test("an Interest that takes the Total due above the top is not written")
    func refusesInterestEdit() async throws {
        try await storeLoan("loan", principal: Self.top, interestBasisPoints: 0, totalDue: Self.top)
        let shown = try #require(try await loansWithAna().loans.first).loan
        let interest = try #require(Interest(basisPoints: 1))
        let before = try await tables.everything()

        await #expect(throws: DomainError.storageFailure) {
            try await loanRepository.edit(shown, with: LoanChanges(interest: interest))
        }

        #expect(try await tables.everything() == before)
    }

    @Test("a Loan edited to a Total due of exactly the top is read")
    func readsEditedToTheTop() async throws {
        try await storeLoan("loan", principal: Self.top / 2, interestBasisPoints: 0, totalDue: Self.top / 2)
        let shown = try #require(try await loansWithAna().loans.first).loan
        let interest = try #require(Interest(basisPoints: 10_000))

        try await loanRepository.edit(shown, with: LoanChanges(interest: interest))

        #expect(try await loansWithAna().totalDue == (try Amount(cents: Self.top)))
    }

    private var loanRepository: GRDBLoanRepository {
        let lastDayOf2026 = Date(timeIntervalSince1970: 1_798_700_000)
        return GRDBLoanRepository(database: database, clock: FixedClock(now: lastDayOf2026), timeZone: .gmt)
    }

    private func loansWithAna() async throws -> PersonLoans {
        let ledger = try #require(try await first(loanRepository.ledger))
        return try #require(ledger.loans(with: PersonKey(stored: "ana"), .lent))
    }

    private func first<Values: AsyncSequence<Value, DomainError>, Value>(
        _ values: Values
    ) async throws(DomainError) -> Value? {
        var iterator = values.makeAsyncIterator()
        return try await iterator.next(isolation: #isolation)
    }

    private func storeMovement(_ cents: Int64) async throws {
        try await tables.execute(
            """
            INSERT INTO transactions (transactionId, type, amount, occurredAt, accountId, createdAt, updatedAt)
            VALUES ('salary', 'Income', \(cents), '2026-12-01T09:00:00', '\(AccountID.seededCash.rawValue)', 1, 1)
            """)
    }

    private func storeLoan(_ id: String, principal: Int64, interestBasisPoints: Int, totalDue: Int64) async throws {
        try await tables.execute(
            """
            INSERT INTO loans
                (loanId, direction, personName, personKey, principal, interestBps, totalDue, lentAt, createdAt, updatedAt)
            VALUES ('\(id)', 'Lent', 'Ana', 'ana', \(principal), \(interestBasisPoints), \(totalDue),
                    '2026-12-01T09:00:00', 1, 1)
            """)
    }

    private func storePayment(_ cents: Int64, of loanID: String) async throws {
        try await tables.execute(
            """
            INSERT INTO loan_payments (paymentId, loanId, amount, method, paidAt, createdAt, updatedAt)
            VALUES ('payment', '\(loanID)', \(cents), 'Cash', '2026-12-02T09:00:00', 1, 1)
            """)
    }

    private func storeLimit(_ cents: Int64) async throws {
        try await tables.execute(
            "INSERT INTO monthly_limits (month, amount, createdAt, updatedAt) VALUES ('2026-12', \(cents), 1, 1)")
    }
}
