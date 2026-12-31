import CoreDomain
import CoreTesting
import Testing

/// `docs/product/copies.md`, "If the ledger changed meanwhile".
struct SameRowsTests {
    private let shown: Ledger
    private var phone: EditableLedger

    init() throws {
        phone = try EditableLedger.example()
        shown = phone.ledger
    }

    @Test("the order of the rows is no change")
    mutating func ignoresTheOrder() {
        phone.accounts.reverse()
        phone.categories.reverse()

        #expect(phone.ledger != shown)
        #expect(phone.ledger.hasSameRows(as: shown))
    }

    @Test("an Amount corrected is a change, with the same counts")
    mutating func seesAnAmount() throws {
        try phone.changeMovement("mov-1", cents: 990)

        #expect(phone.ledger.counts == shown.counts)
        #expect(!phone.ledger.hasSameRows(as: shown))
    }

    @Test("one row less, or one more, in any list is a change", arguments: 0..<6)
    mutating func seesEachList(list: Int) {
        switch list {
        case 0: phone.accounts.removeLast()
        case 1: phone.categories.removeLast()
        case 2: phone.movements.removeLast()
        case 3: phone.loans.removeLast()
        case 4: phone.payments.removeLast()
        default: phone.monthlyLimits.removeLast()
        }

        #expect(!phone.ledger.hasSameRows(as: shown))
        #expect(!shown.hasSameRows(as: phone.ledger))
    }
}
