import CoreDomain
import CoreTesting
import CoreUI
import Foundation

@testable import FeatureTransaction

/// The pad of the limit on 27 December 2026, over the Movements and the limits of a `HomeFixture`.
struct LimitPadFixture {
    let home: HomeFixture

    init() throws {
        home = try HomeFixture()
    }

    func makeLimits(
        clock: (any WallClock)? = nil, writeFailure: DomainError? = nil, writeGate: AsyncStream<Void>? = nil
    ) -> InMemoryMonthlyLimitRepository {
        InMemoryMonthlyLimitRepository(
            clock: clock ?? home.decemberNoon, timeZone: home.lima, writeFailure: writeFailure, writeGate: writeGate)
    }

    func makeModel(
        movements: any MovementRepository, limits: InMemoryMonthlyLimitRepository? = nil,
        clock: (any WallClock)? = nil
    ) -> LimitPadModel {
        LimitPadModel(
            movements: movements, limits: limits ?? makeLimits(clock: clock), clock: clock ?? home.decemberNoon,
            timeZone: home.lima)
    }

    /// Open, read and with nobody reading any more.
    func makeOpenModel(
        limitCents: Int64? = nil, limits: InMemoryMonthlyLimitRepository? = nil
    ) async throws -> LimitPadModel {
        let changes = try limitCents.map { [try home.makeLimit(cents: $0, month: 11)] } ?? []
        let model = makeModel(movements: home.makeRepository(limitChanges: changes), limits: limits)
        let reading = model.readLikeTheScreen()
        await model.wait { $0.contents != nil }
        reading.cancel()
        return model
    }
}
