import CoreDomain
import CoreTesting
import Testing

/// `docs/product/copies.md`, "What is only on this phone" and its worked examples. The copy is the example file.
struct OnlyOnPhoneTests {
    private let copy: Ledger
    private var phone: EditableLedger

    init() throws {
        phone = try EditableLedger.example()
        copy = phone.ledger
    }

    private var onlyHere: OnlyOnPhone {
        OnlyOnPhone(on: phone.ledger, landing: copy)
    }

    @Test("the phone in use of the worked example")
    mutating func phoneInUse() throws {
        let interbank = Account(id: AccountID("acc-interbank"), name: "Interbank", type: .bank)
        let gato = category("cat-gato", "Gato")
        let hijos = category("cat-hijos", "Hijos")
        phone.accounts = [phone.accounts[0], interbank]
        phone.categories = Ledger.seeded.categories + [gato, hijos]
        phone.removeMovements("mov-5")
        try phone.changeMovement("mov-3", cents: 990)
        phone.movements += [try movement("mov-6"), try movement("mov-7")]
        phone.loans = [phone.loans[1], try loan("loan-carla")]
        phone.payments = [
            try payment("pay-1", of: "loan-rosa"), try payment("pay-9", of: "loan-rosa"),
            try payment("pay-carla", of: "loan-carla"),
        ]
        phone.monthlyLimits = [try limit(11, 100_000), try limit(12, 180_000)]

        #expect(onlyHere.movements == 2)
        #expect(onlyHere.loans == 1)
        #expect(onlyHere.payments == 1)
        #expect(onlyHere.limits == .inForce(try Amount(cents: 180_000)))
        #expect(onlyHere.accounts == [interbank])
        #expect(onlyHere.categories == [gato, hijos])
    }

    @Test("nothing is only here when every id lands, also with other content")
    mutating func nothing() throws {
        #expect(onlyHere.isEmpty)

        try phone.changeMovement("mov-1", cents: 990)
        phone.removeMovements("mov-2", "mov-3")
        phone.accounts[1] = Account(id: phone.accounts[1].id, name: "Yape de Ana", type: .wallet)
        #expect(onlyHere.isEmpty)
    }

    @Test("a new install has nothing that is only here")
    mutating func newInstall() {
        phone = EditableLedger(.seeded)

        #expect(onlyHere.isEmpty)
    }

    @Test("the seed as it came is not made by hand, also when the copy has none of it")
    mutating func seedThatDoesNotLand() {
        phone = EditableLedger(.seeded)
        let empty = Ledger(accounts: [], categories: [], movements: [], loans: [], payments: [], monthlyLimits: [])

        #expect(OnlyOnPhone(on: phone.ledger, landing: empty).isEmpty)
    }

    @Test("the Payments of a lost Loan are not told apart")
    mutating func lostLoan() throws {
        phone.loans.append(try loan("loan-carla"))
        phone.payments += try ["a", "b", "c"].map { try payment($0, of: "loan-carla") }

        #expect(onlyHere.loans == 1)
        #expect(onlyHere.payments == 0)
    }

    @Test("a renamed row of the seed counts as made by hand")
    mutating func renamedSeed() {
        let transport = Ledger.seeded.categories[1]
        let taxis = LedgerCategory(
            id: transport.id, name: "Taxis", iconID: transport.iconID, colorID: transport.colorID, type: .spend)
        let wallet = Account(id: Ledger.seeded.accounts[0].id, name: "Billetera", type: .cash)
        phone.categories = [taxis, Ledger.seeded.categories[2]]
        phone.accounts = [wallet]
        let empty = Ledger(accounts: [], categories: [], movements: [], loans: [], payments: [], monthlyLimits: [])

        let onlyHere = OnlyOnPhone(on: phone.ledger, landing: empty)

        #expect(onlyHere.categories == [taxis])
        #expect(onlyHere.accounts == [wallet])
    }

    /// The copy has S/ 1,500 from October, none from November and S/ 2,000 from December.
    @Test("a limit in force that is the one of the copy is not lost")
    mutating func sameLimitInForce() throws {
        phone.monthlyLimits = [try limit(12, 200_000)]

        #expect(onlyHere.limits == nil)
    }

    @Test("a limit in force of another Amount is lost also when the copy sets that Month")
    mutating func anotherAmountInForce() throws {
        phone.monthlyLimits = [try limit(12, 180_000)]

        #expect(onlyHere.limits == .inForce(try Amount(cents: 180_000)))
    }

    @Test("with two Months that the copy leaves without a limit, the earlier ones are lost too")
    mutating func earlierLimits() throws {
        phone.monthlyLimits = [try limit(8, 90_000), try limit(11, 100_000), try limit(12, 180_000)]

        #expect(onlyHere.limits == .inForceAndEarlier(try Amount(cents: 180_000)))
    }

    @Test("limits of September and November, removed in December, are earlier ones")
    mutating func removedLimit() throws {
        phone.monthlyLimits = [try limit(9, 90_000), try limit(11, 100_000), try limit(12, nil)]
        var copyWithout = try EditableLedger.example()
        copyWithout.monthlyLimits = []

        #expect(OnlyOnPhone(on: phone.ledger, landing: copyWithout.ledger).limits == .earlier)
    }

    @Test("a row that only removed the limit loses nothing")
    mutating func removedOnly() throws {
        phone.monthlyLimits = [try limit(12, nil)]

        #expect(onlyHere.limits == nil)
    }

    private func category(_ id: String, _ name: String) -> LedgerCategory {
        LedgerCategory(id: CategoryID(id), name: name, iconID: "gift", colorID: "teal", type: .spend)
    }

    private func movement(_ id: String) throws -> Movement {
        Movement(
            id: MovementID(id), type: .spend, amount: try Amount(cents: 100), description: "",
            occurredAt: try .fixture("2026-12-20"), accountID: AccountID("acc-interbank"), categoryID: nil)
    }

    private func loan(_ id: String) throws -> Loan {
        try LoanWithPayments.fixture(id, person: "Carla", cents: 5_000, on: "2026-12-20").loan
    }

    private func payment(_ id: String, of loanID: String) throws -> Payment {
        Payment(
            id: PaymentID(id), loanID: LoanID(loanID), amount: try Amount(cents: 100), method: .cash,
            paidAt: try .fixture("2026-12-21"), note: "")
    }

    private func limit(_ month: Int, _ cents: Int64?) throws -> MonthlyLimitChange {
        MonthlyLimitChange(
            month: try Month(year: 2026, month: month), amount: try cents.map { try Amount(cents: $0) })
    }
}
