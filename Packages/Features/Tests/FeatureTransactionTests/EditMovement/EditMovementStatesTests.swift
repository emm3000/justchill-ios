import CoreDomain
import CoreTesting
import Testing

@testable import FeatureTransaction

@Suite(.timeLimit(.minutes(1)))
struct EditMovementStatesTests {
    private let fixture: EditMovementFixture

    init() throws {
        fixture = try EditMovementFixture()
    }

    @Test("a page that could not be read says so, and reads again when asked")
    func readsAgain() async throws {
        let accounts = ScriptedAccountRepository(reads: [
            [.failure(.storageFailure)], [.success([fixture.yapeAccount])],
        ])
        let model = fixture.makeModel(
            movements: InMemoryMovementRepository(movements: [try fixture.makeLunch()]), accounts: accounts)
        #expect(model.phase == .loading)
        let reading = model.readLikeTheScreen()
        defer { reading.cancel() }
        await model.wait { $0.phase == .failed }

        model.readAgain()
        #expect(model.phase == .loading)
        await model.wait { $0.edited?.account != nil && $0.phase != .loading }

        #expect(model.edited?.account == fixture.yapeAccount)
    }

    @Test("a later read that fails says nothing, and the next thing the person does reads again")
    func readsAgainOnNextAction() async throws {
        let accounts = ScriptedAccountRepository(reads: [
            [.success([fixture.yapeAccount]), .failure(.storageFailure)],
            [.success([fixture.yapeAccount, fixture.cashAccount])],
        ])
        let model = fixture.makeModel(
            movements: InMemoryMovementRepository(movements: [try fixture.makeLunch()]), accounts: accounts)
        let observing = await model.open()
        defer { observing.cancel() }
        await model.wait { $0.isOutdated }
        #expect(model.phase != .failed)

        model.changeAmount(to: try Amount(cents: 2_500))

        await model.wait { $0.allAccounts.count == 2 }
        #expect(model.hasChanges)
    }
}
