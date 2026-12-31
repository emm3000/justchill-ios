import CoreDomain
import CoreTesting
import Foundation
import Testing

@testable import CoreDatabase

/// The top of a stored Amount. Only a damaged database holds one above it.
struct StoredAmountTests {
    private static let largestOfACopy: Int64 = 1_000_000_000_000
    /// A Principal of a copy, edited to an Interest of 100%.
    private static let top: Int64 = 2_000_000_000_000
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

    @Test("the largest Amounts of a copy, and what an edit can make of them, are read and added up")
    func readsLargestAmounts() async throws {
        try await storeMovement(Self.largestOfACopy)
        try await storeLimit(Self.largestOfACopy)
        // A copy can bring an Interest out of range. Its Total due has the top of a copy.
        try await storeLoan(
            "as-copied", principal: Self.largestOfACopy, interestBasisPoints: Int(Int32.max),
            totalDue: Self.largestOfACopy)
        try await storeLoan(
            "edited", principal: Self.largestOfACopy, interestBasisPoints: 10_000, totalDue: Self.top)
        try await storePayment(Self.top, of: "edited")
        let repository = GRDBSnapshotRepository(database: database, clock: FixedClock(now: .distantPast))

        let ledger = try await repository.ledger()
        let loans = try #require(try await first(loanRepository.ledger))
        let ana = try #require(loans.loans(with: PersonKey(stored: "ana"), .lent))

        let largest = try Amount(cents: Self.largestOfACopy)
        #expect(ledger.movements.map(\.amount) == [largest])
        #expect(ledger.monthlyLimits.map(\.amount) == [largest])
        #expect(ana.totalDue == (try Amount(cents: 3_000_000_000_000)))
        #expect(ana.balance == loans.loan(LoanID("as-copied"))?.remaining)
    }

    private var loanRepository: GRDBLoanRepository {
        GRDBLoanRepository(database: database, clock: FixedClock(now: .distantPast), timeZone: .gmt)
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
