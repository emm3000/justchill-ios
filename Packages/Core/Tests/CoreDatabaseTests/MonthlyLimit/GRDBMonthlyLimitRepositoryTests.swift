import CoreDomain
import CoreTesting
import Foundation
import GRDB
import Testing

@testable import CoreDatabase

/// The worked examples of `docs/product/monthly-limit.md`, and what a write owes the table.
struct GRDBMonthlyLimitRepositoryTests {
    private static let inNovember = "2026-11-15T17:00:00Z"
    private static let inDecember = "2026-12-15T17:00:00Z"
    private static let inJanuary = "2027-01-15T17:00:00Z"

    private let october: Month
    private let november: Month
    private let december: Month
    private let january: Month
    private let february: Month
    private let directory: TemporaryDirectory
    private let database: AppDatabase
    private let clock: MovableClock
    private let repository: GRDBMonthlyLimitRepository

    init() throws {
        october = try Month(year: 2026, month: 10)
        november = try Month(year: 2026, month: 11)
        december = try Month(year: 2026, month: 12)
        january = try Month(year: 2027, month: 1)
        february = try Month(year: 2027, month: 2)
        directory = try TemporaryDirectory()
        database = try AppDatabase.open(at: directory.databaseURL)
        clock = try MovableClock(Self.inNovember)
        repository = GRDBMonthlyLimitRepository(
            database: database, clock: clock, timeZone: try .fixture("America/Lima"))
    }

    @Test("with no row, no Month has a limit", .timeLimit(.minutes(1)))
    func startsWithNone() async throws {
        #expect(try await liveRows() == [])
        #expect(try await limits(of: [october, november, december]) == [nil, nil, nil])
    }

    @Test("a limit set in November holds from November on", .timeLimit(.minutes(1)))
    func setsFromTheCurrentMonth() async throws {
        try await set(150_000)

        #expect(try await liveRows() == ["2026-11 150000"])
        #expect(try await limits(of: [october, november, december, january]) == [nil, 150_000, 150_000, 150_000])
    }

    @Test("a change in December leaves November as it was", .timeLimit(.minutes(1)))
    func keepsClosedMonths() async throws {
        try await set(150_000)
        try clock.move(to: Self.inDecember)
        try await set(200_000)

        #expect(try await liveRows() == ["2026-11 150000", "2026-12 200000"])
        #expect(try await limits(of: [november, december, january]) == [150_000, 200_000, 200_000])
    }

    @Test("removing it writes an empty row, so an earlier limit does not come back", .timeLimit(.minutes(1)))
    func removesFromTheCurrentMonth() async throws {
        try await set(150_000)
        try clock.move(to: Self.inDecember)
        try await set(200_000)
        try clock.move(to: Self.inJanuary)
        try await repository.removeLimit()

        #expect(try await liveRows() == ["2026-11 150000", "2026-12 200000", "2027-01 empty"])
        #expect(try await limits(of: [november, december, january, february]) == [150_000, 200_000, nil, nil])
    }

    @Test("a second change in the same Month replaces the first", .timeLimit(.minutes(1)))
    func replacesInTheSameMonth() async throws {
        try await set(150_000)
        try await set(200_000)

        #expect(try await liveRows() == ["2026-11 200000"])
        #expect(try await limits(of: [november]) == [200_000])
    }

    @Test("set and removed in the same Month leaves no limit", .timeLimit(.minutes(1)))
    func removesInTheSameMonth() async throws {
        try await set(150_000)
        try await repository.removeLimit()

        #expect(try await liveRows() == ["2026-11 empty"])
        #expect(try await limits(of: [october, november, december]) == [nil, nil, nil])
    }

    @Test("a write deletes the rows of later Months", .timeLimit(.minutes(1)))
    func deletesLaterMonths() async throws {
        try clock.move(to: Self.inJanuary)
        try await set(200_000)
        try clock.move(to: Self.inNovember)
        try await set(150_000)

        #expect(try await liveRows() == ["2026-11 150000"])
        #expect(try await deletedMonths() == ["2027-01"])
        #expect(try await limits(of: [november, january]) == [150_000, 150_000])
    }

    @Test("removing it also deletes the rows of later Months", .timeLimit(.minutes(1)))
    func removingDeletesLaterMonths() async throws {
        try clock.move(to: Self.inJanuary)
        try await set(200_000)
        try clock.move(to: Self.inNovember)
        try await repository.removeLimit()

        #expect(try await liveRows() == ["2026-11 empty"])
        #expect(try await deletedMonths() == ["2027-01"])
    }

    @Test("writing over a deleted row revives it", .timeLimit(.minutes(1)))
    func revivesADeletedRow() async throws {
        try clock.move(to: Self.inJanuary)
        try await set(200_000)
        try clock.move(to: Self.inNovember)
        try await set(150_000)
        try clock.move(to: Self.inJanuary)
        try await set(200_000)

        #expect(try await liveRows() == ["2026-11 150000", "2027-01 200000"])
        #expect(try await limits(of: [december, january]) == [150_000, 200_000])
    }

    @Test("a revived row keeps when it was first written", .timeLimit(.minutes(1)))
    func keepsTheCreationTime() async throws {
        try clock.move(to: Self.inJanuary)
        try await set(200_000)
        let written = clock.now.epochMilliseconds
        try clock.move(to: Self.inNovember)
        try await set(150_000)
        try clock.move(to: "2027-01-20T17:00:00Z")
        try await set(200_000)

        let row = try await times(of: "2027-01")
        #expect(row == [written, clock.now.epochMilliseconds, nil])
    }

    @Test("a deleted row says when it was deleted")
    func stampsTheDeletion() async throws {
        try clock.move(to: Self.inJanuary)
        try await set(200_000)
        let written = clock.now.epochMilliseconds
        try clock.move(to: Self.inNovember)
        try await set(150_000)

        let row = try await times(of: "2027-01")
        #expect(row == [written, clock.now.epochMilliseconds, clock.now.epochMilliseconds])
    }

    @Test("the current Month is the one of the time zone of the phone")
    func takesTheMonthOfTheTimeZone() async throws {
        try clock.move(to: "2026-12-01T04:59:59Z")
        try await set(150_000)

        #expect(try await liveRows() == ["2026-11 150000"])
    }

    @Test("a write that fails half way changes nothing")
    func writesAllOrNothing() async throws {
        try clock.move(to: Self.inJanuary)
        try await set(200_000)
        try clock.move(to: Self.inNovember)
        try await database.writer.write { db in
            try db.execute(
                sql: """
                    CREATE TRIGGER refuse BEFORE INSERT ON monthly_limits
                    BEGIN SELECT RAISE(ABORT, 'refused'); END
                    """)
        }

        await #expect(throws: DomainError.storageFailure) {
            try await set(150_000)
        }
        #expect(try await liveRows() == ["2027-01 200000"])
    }

    @Test("a write arrives with no new subscription", .timeLimit(.minutes(1)))
    func observesWrites() async throws {
        var iterator: any AsyncIteratorProtocol<Amount?, DomainError> = repository.limit(for: november)
            .makeAsyncIterator()
        _ = try await iterator.next(isolation: #isolation)

        try await set(150_000)
        let limit = try #require(try await iterator.next(isolation: #isolation))

        #expect(limit?.cents == 150_000)
    }

    private func set(_ cents: Int64) async throws {
        try await repository.set(try #require(MonthlyLimit(try Amount(cents: cents))))
    }

    private func limits(of months: [Month]) async throws -> [Int64?] {
        var limits: [Int64?] = []
        for month in months {
            var iterator: any AsyncIteratorProtocol<Amount?, DomainError> = repository.limit(for: month)
                .makeAsyncIterator()
            let limit = try #require(try await iterator.next(isolation: #isolation))
            limits.append(limit?.cents)
        }
        return limits
    }

    private func liveRows() async throws -> [String] {
        try await database.writer.read { db in
            try String.fetchAll(
                db,
                sql: """
                    SELECT month || ' ' || IFNULL(amount, 'empty') FROM monthly_limits
                    WHERE deletedAt IS NULL ORDER BY month
                    """)
        }
    }

    private func deletedMonths() async throws -> [String] {
        try await database.writer.read { db in
            try String.fetchAll(db, sql: "SELECT month FROM monthly_limits WHERE deletedAt IS NOT NULL ORDER BY month")
        }
    }

    /// `createdAt`, `updatedAt` and `deletedAt` of the row of a Month.
    private func times(of month: String) async throws -> [Int64?] {
        try await database.writer.read { db in
            let row = try #require(
                try Row.fetchOne(db, sql: "SELECT * FROM monthly_limits WHERE month = ?", arguments: [month]))
            return [row["createdAt"], row["updatedAt"], row["deletedAt"]]
        }
    }
}
