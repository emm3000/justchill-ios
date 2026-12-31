import CoreDomain
import CoreTesting
import Testing

@testable import FeatureTransaction

/// "Reintentar", and coming back to Inicio after a failure.
@Suite(.timeLimit(.minutes(1)))
struct HomeReadAgainTests {
    private let fixture: HomeFixture

    init() throws {
        fixture = try HomeFixture()
    }

    @Test("reading again with nothing on screen goes back to loading")
    func loadsAgain() async {
        let model = fixture.makeModel(movements: FailingMovementRepository(failure: .storageFailure))
        await model.observe()

        model.readAgain()

        #expect(model.phase == .loading)
    }

    @Test("reading again after a failure shows the Month")
    func showsMonthAfterFailure() async throws {
        let movements = fixture.makeRepository(
            try fixture.makeMovement(cents: 1_250, month: 12, day: 1), ledgerFailure: .storageFailure)
        let model = fixture.makeModel(movements: movements)
        let reading = model.readLikeTheScreen()
        defer { reading.cancel() }
        await model.wait { $0.phase == .failed }

        movements.stopFailing()
        model.readAgain()
        await model.wait { $0.ledger != nil }

        #expect(model.answer?.spend == (try Amount(cents: 1_250)))
    }

    @Test("reading again with a Month on screen keeps it, outdated, until the answer comes")
    func keepsOutdatedMonth() async throws {
        let model = try await makeOutdatedModel()

        model.readAgain()

        #expect(model.isOutdated)
        #expect(model.answer?.spend == (try Amount(cents: 1_250)))
    }

    @Test("the answer of a read that works takes the notice away")
    func clearsNotice() async throws {
        let model = try await makeOutdatedModel()
        let reading = model.readLikeTheScreen()
        defer { reading.cancel() }

        model.readAgain()
        await model.wait { !$0.isOutdated }

        #expect(model.answer?.spend == (try Amount(cents: 1_250)))
    }

    @Test("coming back after a first read that failed reads again")
    func readsAgainOnReturn() async {
        let model = fixture.makeModel(movements: FailingMovementRepository(failure: .storageFailure))
        await model.observe()
        let failedRequest = model.readRequest

        model.comeBack()

        #expect(model.readRequest != failedRequest)
    }

    @Test("coming back to an outdated Month reads again")
    func readsOutdatedAgainOnReturn() async throws {
        let model = try await makeOutdatedModel()
        let failedRequest = model.readRequest

        model.comeBack()

        #expect(model.readRequest != failedRequest)
    }

    @Test("coming back to a Month that was read does not read it again")
    func keepsReadingOnReturn() async throws {
        let model = fixture.makeModel(movements: fixture.makeRepository())
        let reading = model.readLikeTheScreen()
        defer { reading.cancel() }
        await model.wait { $0.ledger != nil }
        let request = model.readRequest

        model.comeBack()

        #expect(model.readRequest == request)
    }

    /// Read once, and failed after. Nobody is reading when it returns.
    private func makeOutdatedModel() async throws -> HomeModel {
        let movements = fixture.makeRepository(try fixture.makeMovement(cents: 1_250, month: 12, day: 1))
        let model = fixture.makeModel(movements: movements)
        let reading = Task { await model.observe() }
        await model.wait { $0.ledger != nil }
        movements.failLedgerReads(with: .storageFailure)
        await reading.value
        return model
    }
}
