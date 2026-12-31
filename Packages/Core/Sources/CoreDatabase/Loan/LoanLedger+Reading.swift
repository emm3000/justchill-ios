import CoreDomain
import Foundation
import GRDB

extension LoanLedger {
    init(reading loans: QueryInterfaceRequest<LoanRecord>, from db: Database) throws {
        let payments = try PaymentRecord.live()
            .filter(loans.select(LoanRecord.loanID).contains(PaymentRecord.loanID))
            .fetchAll(db)
            .map { try Payment($0) }
        let paymentsOfLoan = Dictionary(grouping: payments, by: \.loanID)
        self.init(
            try loans.fetchAll(db).map { record in
                let loan = try Loan(record)
                return LoanWithPayments(
                    loan: loan,
                    savedAt: Date(epochMilliseconds: record.createdAt),
                    payments: paymentsOfLoan[loan.id] ?? []
                )
            })
    }
}

extension LoanRecord {
    static func live(_ id: LoanID) -> QueryInterfaceRequest<LoanRecord> {
        live().filter(loanID == id.rawValue)
    }

    static func live(with people: [PersonKey]) -> QueryInterfaceRequest<LoanRecord> {
        live().filter(people.map(\.rawValue).contains(personKey))
    }
}
