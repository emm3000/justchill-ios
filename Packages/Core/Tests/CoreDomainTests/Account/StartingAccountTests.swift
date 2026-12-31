import CoreDomain
import Testing

struct StartingAccountTests {
    private let cashAccount = Account(id: AccountID("cash"), name: "Efectivo", type: .cash)
    private let walletAccount = Account(id: AccountID("wallet"), name: "Yape", type: .wallet)
    private let bankAccount = Account(id: AccountID("bank"), name: "BCP", type: .bank)

    private var accounts: [Account] { [cashAccount, walletAccount, bankAccount] }

    @Test("the Account picked on the pad wins over the last used one")
    func startsWithThePickedOne() {
        #expect(accounts.startingAccount(picked: bankAccount.id, lastUsed: walletAccount.id) == bankAccount)
    }

    @Test("with nothing picked it starts with the last used one")
    func startsWithTheLastUsed() {
        #expect(accounts.startingAccount(picked: nil, lastUsed: walletAccount.id) == walletAccount)
    }

    @Test("with nothing picked or used it starts with the first created")
    func startsWithTheFirst() {
        #expect(accounts.startingAccount(picked: nil, lastUsed: nil) == cashAccount)
    }

    @Test("a picked Account that is gone gives way to the last used one")
    func passesOverAGonePick() {
        #expect(accounts.startingAccount(picked: AccountID("closed"), lastUsed: bankAccount.id) == bankAccount)
    }

    @Test("a last used Account that is gone gives way to the first created")
    func passesOverAGoneLastUsed() {
        #expect(accounts.startingAccount(picked: nil, lastUsed: AccountID("closed")) == cashAccount)
    }

    @Test("with no Account there is none to start with")
    func startsWithNoneWithoutAccounts() {
        #expect([Account]().startingAccount(picked: nil, lastUsed: nil) == nil)
    }
}
