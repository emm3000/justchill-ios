import CoreDomain

struct PaymentRow: Decodable {
    private enum CodingKeys: String, CodingKey {
        case paymentID = "paymentId"
        case loanID = "loanId"
        case amountCents
        case method
        case paidAt
        case note
    }

    let paymentID: String
    let loanID: String
    let amountCents: Int64
    let method: String
    let paidAt: String
    let note: String
}

extension Payment {
    init?(_ row: PaymentRow) {
        guard
            !row.paymentID.hasNUL,
            let amount = Amount(fileCents: row.amountCents), amount != .zero,
            let method = PaymentMethod(rawValue: row.method),
            let paidAt = OccurredAt(fileText: row.paidAt)
        else { return nil }
        self.init(
            id: PaymentID(row.paymentID), loanID: LoanID(row.loanID), amount: amount, method: method,
            paidAt: paidAt, note: row.note.withoutNUL)
    }
}
