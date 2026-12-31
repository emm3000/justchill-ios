import CoreDomain
import CoreTesting
import Testing

/// What a model of Resumen can count on from the fake.
struct InMemoryMonthReportTests {
    private let december: Month

    init() throws {
        december = try Month(year: 2026, month: 12)
    }

    @Test("it reads the Month from what is stored", .timeLimit(.minutes(1)))
    func readsWhatIsStored() async throws {
        var stored = ReportFixture()
        try stored.spend(100, "2026-12-01", in: ReportFixture.food, with: ReportFixture.yape)
        try stored.spend(200, "2026-08-01")
        try stored.limit(150_000, from: 2026, 9)
        let repository = repository(stored)

        var iterator = repository.ledger(for: december).makeAsyncIterator()
        let ledger = try await iterator.next(isolation: #isolation)

        #expect(try ledger == stored.ledger(2026, 12))
    }

    @Test("a read already running gets what is stored later", .timeLimit(.minutes(1)))
    func follows() async throws {
        var stored = ReportFixture()
        let repository = repository(stored)
        var iterator = repository.ledger(for: december).makeAsyncIterator()
        _ = try await iterator.next(isolation: #isolation)

        try stored.spend(100, "2026-12-01")
        repository.store(stored.movements)
        let ledger = try await iterator.next(isolation: #isolation)

        #expect(ledger?.monthLedger.listed.count == 1)
    }

    @Test("a failure reaches the reads running and the ones asked for, until it stops", .timeLimit(.minutes(1)))
    func fails() async throws {
        let repository = repository(ReportFixture())
        var running = repository.ledger(for: december).makeAsyncIterator()
        _ = try await running.next(isolation: #isolation)

        repository.failReads(with: .storageFailure)

        await #expect(throws: DomainError.storageFailure) { try await running.next(isolation: #isolation) }
        var asked = repository.ledger(for: december).makeAsyncIterator()
        await #expect(throws: DomainError.storageFailure) { try await asked.next(isolation: #isolation) }

        repository.stopFailing()
        var again = repository.ledger(for: december).makeAsyncIterator()
        #expect(try await again.next(isolation: #isolation) != nil)
    }

    private func repository(_ stored: ReportFixture) -> InMemoryMonthReportRepository {
        InMemoryMonthReportRepository(
            movements: stored.movements,
            categories: stored.categories,
            accounts: stored.accounts,
            deletedAccountIDs: stored.deletedAccountIDs,
            limitChanges: stored.limitChanges
        )
    }
}
