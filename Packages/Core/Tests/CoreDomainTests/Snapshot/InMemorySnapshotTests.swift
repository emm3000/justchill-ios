import CoreDomain
import CoreTesting
import Testing

/// The fake refuses and compares as the database does.
struct InMemorySnapshotTests {
    private let copy: Ledger

    init() throws {
        copy = try EditableLedger.example().ledger
    }

    @Test("a Restore replaces the ledger shown and counts what landed")
    func replaces() async throws {
        let repository = InMemorySnapshotRepository()

        let landed = try await repository.restore(copy, replacing: repository.ledger())

        #expect(landed == copy.counts)
        #expect(try await repository.ledger() == copy)
    }

    @Test("a ledger changed since it was shown is not replaced")
    func refusesAChangedLedger() async throws {
        let repository = InMemorySnapshotRepository(ledger: copy)
        let shown = try await repository.ledger()
        var changed = try EditableLedger.example()
        try changed.changeMovement("mov-1", cents: 990)
        repository.changeElsewhere(changed.ledger)

        await #expect(throws: DomainError.changedSinceShown) {
            try await repository.restore(.seeded, replacing: shown)
        }
        #expect(repository.stored == changed.ledger)
    }

    @Test("a Restore that fails changes nothing, and can be tried again")
    func failsWhole() async throws {
        let repository = InMemorySnapshotRepository(writeFailure: .storageFailure)
        await #expect(throws: DomainError.storageFailure) {
            try await repository.restore(copy, replacing: .seeded)
        }
        #expect(repository.stored == .seeded)

        repository.stopFailing()
        _ = try await repository.restore(copy, replacing: .seeded)
        #expect(repository.stored == copy)
    }

    @Test("the Movements of the table come with their Category and their Account")
    func listsMovements() async throws {
        let repository = InMemorySnapshotRepository(ledger: copy)

        let listed = try await repository.listedMovements()

        #expect(listed.map(\.movement) == copy.movements)
        #expect(listed.map(\.account.name) == ["Efectivo", "Yape", "Efectivo", "Yape", "Efectivo"])
        #expect(listed.map { $0.category?.name } == [nil, "Mascotas", "Comida", "Sueldo", "Comida"])
    }

    @Test("a read of the table that fails hands over nothing")
    func failsToList() async {
        let repository = InMemorySnapshotRepository(readFailure: .storageFailure)

        await #expect(throws: DomainError.storageFailure) { try await repository.listedMovements() }
    }

    @Test("a read that fails hands over nothing")
    func failsToRead() async {
        let repository = InMemorySnapshotRepository(readFailure: .storageFailure)

        await #expect(throws: DomainError.storageFailure) { try await repository.ledger() }
    }

    @Test("asked by a page that was already left, a Restore writes nothing")
    func refusesWhenCancelled() async {
        let repository = InMemorySnapshotRepository()

        let task = Task { [copy] in
            withUnsafeCurrentTask { $0?.cancel() }
            _ = try await repository.restore(copy, replacing: .seeded)
        }

        await #expect(throws: DomainError.storageFailure) { try await task.value }
        #expect(repository.stored == .seeded)
    }
}
