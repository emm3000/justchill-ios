import CoreDomain
import CoreTesting
import Foundation

@testable import FeatureTransaction

struct SplitFixture {
    let lima: TimeZone
    let mondayAfternoon: FixedClock
    let yapeAccount = Account(id: AccountID("yape"), name: "Yape", type: .wallet)
    let food = Category(id: "food", name: "Comida", type: .spend, order: 1)

    init() throws {
        lima = try TimeZone.fixture("America/Lima")
        mondayAfternoon = try FixedClock("2026-12-28T20:00:00Z")
    }

    func makeModel(
        movements: any MovementRepository,
        loans: (any LoanRepository)? = nil,
        accounts: (any AccountRepository)? = nil,
        clock: (any WallClock)? = nil
    ) throws -> SplitModel {
        SplitModel(
            movementID: MovementID("lunch"),
            movements: movements,
            loans: try loans ?? makeLoans(AnaLoans.both()),
            accounts: accounts ?? InMemoryAccountRepository(accounts: [yapeAccount]),
            categories: InMemoryCategoryRepository(categories: [food], clock: mondayAfternoon),
            clock: clock ?? mondayAfternoon,
            timeZone: lima
        )
    }

    func makeLoans(
        _ loans: [LoanWithPayments], ledgerFailure: DomainError? = nil, withholdsLedger: Bool = false
    ) -> InMemoryLoanRepository {
        InMemoryLoanRepository(
            loans: loans, clock: mondayAfternoon, timeZone: lima, ledgerFailure: ledgerFailure,
            withholdsLedger: withholdsLedger)
    }

    func makeLunch(
        _ type: MovementType = .spend, cents: Int64 = 8_000, note: String = "Almuerzo",
        accountID: AccountID = AccountID("yape"), categoryID: CategoryID? = CategoryID("food")
    ) throws -> Movement {
        Movement(
            id: MovementID("lunch"), type: type, amount: try Amount(cents: cents), description: note,
            occurredAt: try .fixture("2026-12-20 13:45:00"), accountID: accountID, categoryID: categoryID)
    }
}
