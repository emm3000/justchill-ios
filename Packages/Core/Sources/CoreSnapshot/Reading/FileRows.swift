/// What a file of this version holds, as it is written. Decoding fails when a name is missing or has another type,
/// and then the whole file is damaged. A row that decodes can still mean nothing: `SnapshotReading.init` decides.
///
/// `recurringMovements` is not here because iOS does not look at it.
struct FileRows: Decodable {
    let exportedAt: Int64
    let appVersion: String
    let accounts: [AccountRow]
    let categories: [CategoryRow]
    let transactions: [MovementRow]
    let loans: [LoanRow]
    let loanPayments: [PaymentRow]
    let monthlyLimits: [MonthlyLimitRow]
}

/// A value that can be `null` but whose name cannot be missing. An optional would accept both.
struct Nullable<Value: Decodable>: Decodable {
    let value: Value?

    init(from decoder: any Decoder) throws {
        let container = try decoder.singleValueContainer()
        value = container.decodeNil() ? nil : try container.decode(Value.self)
    }
}
