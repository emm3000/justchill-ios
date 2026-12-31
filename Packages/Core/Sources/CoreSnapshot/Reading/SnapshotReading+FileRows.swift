import CoreDomain
import Foundation

extension SnapshotReading {
    /// The steps of `docs/product/copy-file.md`, "Rows that are left out", in its order. Only the file decides:
    /// nothing stored on the phone completes a row.
    init(_ rows: FileRows) {
        let accounts = LandingRows(rows.accounts, id: \.id) { Account($0) }
        let categories = LandingRows(rows.categories, id: \.id) { LedgerCategory($0) }
        let movements = LandingRows(rows.transactions, id: \.id) { Movement($0) }
        let loans = LandingRows(rows.loans, id: \.id) { Loan($0) }
        let payments = LandingRows(rows.loanPayments, id: \.id) { Payment($0) }
        let monthlyLimits = LandingRows(rows.monthlyLimits, id: \.month) { MonthlyLimitChange($0) }

        let accountIDs = Set(accounts.values.map(\.id))
        let movementsWithAccount = movements.values.filter { accountIDs.contains($0.accountID) }

        let loanIDs = Set(loans.values.map(\.id))
        let paymentsWithLoan = payments.values.filter { loanIDs.contains($0.loanID) }
        // The Payments of a Loan that was left out go with it: that Loan is already counted.
        let loanIDsInFile = Set(rows.loans.map { LoanID($0.loanID) })
        let paymentsOfNoLoan = payments.values.filter { !loanIDsInFile.contains($0.loanID) }

        let typeOfCategory = Dictionary(uniqueKeysWithValues: categories.values.map { ($0.id, $0.type) })

        self.init(
            snapshot: Snapshot(
                ledger: Ledger(
                    accounts: accounts.values,
                    categories: categories.values,
                    movements: movementsWithAccount.map { $0.keepingCategory(ifIn: typeOfCategory) },
                    loans: loans.values,
                    payments: paymentsWithLoan,
                    monthlyLimits: monthlyLimits.values
                ),
                exportedAt: Date(epochMilliseconds: rows.exportedAt),
                appVersion: rows.appVersion
            ),
            leftOutCount: accounts.leftOutCount + categories.leftOutCount + movements.leftOutCount
                + (movements.values.count - movementsWithAccount.count) + loans.leftOutCount + payments.leftOutCount
                + paymentsOfNoLoan.count + monthlyLimits.leftOutCount
        )
    }
}

extension Movement {
    /// Uncategorized when its Category did not land, or is of the other type.
    fileprivate func keepingCategory(ifIn typeOfCategory: [CategoryID: CategoryType]) -> Movement {
        guard let categoryID, typeOfCategory[categoryID] != CategoryType(for: type) else { return self }
        return Movement(
            id: id, type: type, amount: amount, description: description, occurredAt: occurredAt,
            accountID: accountID, categoryID: nil)
    }
}
