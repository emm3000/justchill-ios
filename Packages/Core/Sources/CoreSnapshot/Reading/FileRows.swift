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

// An optional would also accept a row where the name is missing.
struct Nullable<Value: Decodable>: Decodable {
    let value: Value?

    init(from decoder: any Decoder) throws {
        let container = try decoder.singleValueContainer()
        value = container.decodeNil() ? nil : try container.decode(Value.self)
    }
}
