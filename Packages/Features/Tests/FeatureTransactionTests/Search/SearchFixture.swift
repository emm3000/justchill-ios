import CoreDomain
import CoreTesting
import Foundation
import Observation

@testable import FeatureTransaction

/// Buscar over the ledger of the worked examples, on 27 December 2026.
struct SearchFixture {
    let repository: InMemoryMovementRepository

    init(ledgerFailure: DomainError? = nil) throws {
        repository = SearchExample.repository(try SearchExample.movements(), ledgerFailure: ledgerFailure)
    }

    func makeModel(
        categories: (any CategoryRepository)? = nil,
        clock: any WallClock = FixedClock(now: SearchExample.noon),
        pause: @escaping (Duration) async throws -> Void = { _ in }
    ) -> SearchModel {
        SearchModel(
            movements: repository,
            categories: categories
                ?? InMemoryCategoryRepository(categories: SearchExample.liveCategories, clock: clock),
            clock: clock,
            timeZone: .gmt,
            pause: pause
        )
    }
}

/// Holds each pause until `end()`, or until its task is cancelled.
@Observable
final class HeldPause {
    private(set) var asked: [Duration] = []
    private let gate = AsyncStream.makeStream(of: Void.self)

    func wait(_ duration: Duration) async throws {
        asked.append(duration)
        for await _ in gate.stream {}
        try Task.checkCancellation()
    }

    func end() {
        gate.continuation.finish()
    }

    func waitUntilAsked(_ count: Int) async {
        for await asked in Observations({ self.asked.count }) where asked == count {
            return
        }
    }
}
