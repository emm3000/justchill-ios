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

/// Holds every pause until `end()`. A cancelled one ends alone, and the others stay held.
@Observable
final class HeldPause {
    private(set) var asked: [Duration] = []
    private var held: [AsyncStream<Void>.Continuation] = []
    private var hasEnded = false

    func wait(_ duration: Duration) async throws {
        // Each pause has its own stream, because cancelling who waits on a stream finishes it for all.
        let (stream, continuation) = AsyncStream.makeStream(of: Void.self)
        held.append(continuation)
        if hasEnded { continuation.finish() }
        asked.append(duration)
        for await _ in stream {}
        try Task.checkCancellation()
    }

    func end() {
        hasEnded = true
        for continuation in held { continuation.finish() }
    }

    func waitUntilAsked(_ count: Int) async {
        for await asked in Observations({ self.asked.count }) where asked == count {
            return
        }
    }
}
