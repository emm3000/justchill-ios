import CoreDomain
import Testing

struct IDTests {
    // Equal as Swift texts, and stored with other bytes.
    private let composed = "ba\u{F1}o"
    private let decomposed = "ban\u{303}o"

    @Test("two ids that look alike and are stored with other bytes are two ids")
    func tellsSpellingsApart() {
        #expect(AccountID(composed) != AccountID(decomposed))
        #expect(CategoryID(composed) != CategoryID(decomposed))
        #expect(MovementID(composed) != MovementID(decomposed))
        #expect(LoanID(composed) != LoanID(decomposed))
        #expect(PaymentID(composed) != PaymentID(decomposed))
    }

    @Test("ids in a set follow the same rule")
    func keepsBothInASet() {
        #expect(Set([AccountID(composed), AccountID(decomposed), AccountID(composed)]).count == 2)
    }

    @Test("ids go in the order of their bytes")
    func ordersByBytes() {
        #expect(MovementID(decomposed) < MovementID(composed))
        #expect(LoanID(decomposed) < LoanID(composed))
        #expect(PaymentID(decomposed) < PaymentID(composed))
    }
}
