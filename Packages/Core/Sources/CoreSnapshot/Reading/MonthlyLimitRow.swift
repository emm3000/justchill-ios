import CoreDomain

struct MonthlyLimitRow: Decodable {
    let month: String
    /// `null` when the limit was removed.
    let amountCents: Nullable<Int64>
}

extension MonthlyLimitChange {
    init?(_ row: MonthlyLimitRow) {
        guard let month = Month(fileText: row.month) else { return nil }
        guard let cents = row.amountCents.value else {
            self.init(month: month, amount: nil)
            return
        }
        guard let amount = Amount(fileCents: cents) else { return nil }
        self.init(month: month, amount: amount)
    }
}
