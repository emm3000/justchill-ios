import CoreDomain
import CoreTesting
import Testing

/// The fake behind "Read before, and now it fails".
struct InMemoryMonthLedgerTests {
    @Test("the fake can fail a read after its first value", .timeLimit(.minutes(1)))
    func failsAfterAValue() async throws {
        let repository = InMemoryMovementRepository()
        var iterator: any AsyncIteratorProtocol<MonthLedger, DomainError> =
            repository
            .ledger(for: try Month(year: 2026, month: 12))
            .makeAsyncIterator()
        _ = try #require(try await iterator.next(isolation: #isolation))

        repository.failLedgerReads(with: .storageFailure)

        await #expect(throws: DomainError.storageFailure) {
            _ = try await iterator.next(isolation: #isolation)
        }
    }
}
