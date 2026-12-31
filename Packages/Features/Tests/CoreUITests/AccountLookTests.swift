import CoreDomain
import CoreUI
import Testing
import UIKit

struct AccountLookTests {
    @Test("each type of Account has a symbol that the system has", arguments: AccountType.allCases)
    func hasSymbol(type: AccountType) {
        #expect(UIImage(systemName: AccountLook.symbolName(of: type)) != nil)
    }

    @Test("a deleted Account has a symbol that the system has")
    func hasSymbolWhenDeleted() {
        #expect(UIImage(systemName: AccountLook.deletedSymbolName) != nil)
    }
}
