import CoreDomain
import Testing

/// What stops a delete. `docs/product/accounts.md`, "Deleting".
struct AccountDeletionTests {
    private let cash = Account(id: AccountID("cash"), name: "Efectivo", type: .cash)
    private let bank = Account(id: AccountID("bank"), name: "BCP", type: .bank)

    @Test("the only Account is not deleted, also before counting its Movements")
    func keepsTheOnlyOne() {
        #expect([cash].deletionRefusal(movements: 141) == .onlyAccount)
    }

    @Test("an Account with Movements is not deleted, and it says how many")
    func keepsOneInUse() {
        #expect([cash, bank].deletionRefusal(movements: 214) == .accountInUse(movements: 214))
    }

    @Test("an Account with no Movement is deleted")
    func deletesAnUnusedOne() {
        #expect([cash, bank].deletionRefusal(movements: 0) == nil)
    }
}
