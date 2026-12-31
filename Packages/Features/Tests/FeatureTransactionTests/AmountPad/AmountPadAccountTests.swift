import CoreDomain
import CoreTesting
import Testing

@testable import FeatureTransaction

@Suite(.timeLimit(.minutes(1)))
struct AmountPadAccountTests {
    private let fixture: AmountPadFixture

    init() throws {
        fixture = try AmountPadFixture()
    }

    @Test("the Accounts are offered in the order they were created")
    func offersInOrder() async {
        let model = fixture.makeModel()
        let observing = await model.open()
        defer { observing.cancel() }

        #expect(model.allAccounts == [fixture.cashAccount, fixture.bankAccount])
    }

    @Test("the Account picked on the pad wins over the last used one")
    func picksAccount() async {
        let movements = InMemoryMovementRepository(lastUsedAccountID: fixture.bankAccount.id)
        let model = fixture.makeModel(movements: movements)
        let observing = await model.open()
        defer { observing.cancel() }
        model.type(.five)

        model.pick(fixture.cashAccount.id)
        _ = await model.save(in: fixture.food.id)

        #expect(movements.stored.map(\.accountID) == [fixture.cashAccount.id])
    }

    @Test("with the last used Account unreadable the pad opens with the first one")
    func opensWithFirstAccount() async {
        let model = fixture.makeModel(movements: FailingMovementRepository(failure: .storageFailure))
        let observing = await model.open()
        defer { observing.cancel() }

        #expect(model.account == fixture.cashAccount)
    }

    @Test("a change of type keeps the Account")
    func keepsAccountOnTypeChange() async {
        let model = fixture.makeModel()
        let observing = await model.open()
        defer { observing.cancel() }
        model.pick(fixture.bankAccount.id)

        model.change(to: .income)

        #expect(model.account == fixture.bankAccount)
    }
}
