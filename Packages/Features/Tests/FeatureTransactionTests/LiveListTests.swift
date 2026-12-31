import CoreDomain
import Testing

@testable import FeatureTransaction

struct LiveListTests {
    private let cash = Account(id: AccountID("cash"), name: "Efectivo", type: .cash)
    private let plin = Account(id: AccountID("plin"), name: "Plin", type: .wallet)

    @Test("one just created is there before a read brings it, and a late read does not take it away")
    func keepsCreated() {
        var accounts = LiveList<Account>()
        accounts.reading = .read([cash])

        accounts.add(plin)
        #expect(accounts.elements == [cash, plin])
        accounts.reading = .read([cash])

        #expect(accounts.elements == [cash, plin])
    }

    @Test("once a read brought it, it is there once, and it leaves when it is deleted")
    func followsReads() {
        var accounts = LiveList<Account>()
        accounts.reading = .read([cash])
        accounts.add(plin)

        accounts.reading = .read([cash, plin])
        #expect(accounts.elements == [cash, plin])
        accounts.reading = .read([cash])

        #expect(accounts.elements == [cash])
    }

    @Test("one that a read brought first is there once")
    func addsOnce() {
        var accounts = LiveList<Account>()
        accounts.reading = .read([cash, plin])

        accounts.add(plin)

        #expect(accounts.elements == [cash, plin])
    }
}
