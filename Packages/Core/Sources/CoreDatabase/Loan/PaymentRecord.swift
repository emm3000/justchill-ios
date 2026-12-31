import CoreDomain
import GRDB

struct PaymentRecord: Codable, FetchableRecord, PersistableRecord {
    enum CodingKeys: String, CodingKey {
        case paymentID = "paymentId"
        case loanID = "loanId"
        case amount
        case method
        case paidAt
        case note
        case createdAt
        case updatedAt
    }

    static let databaseTableName = "loan_payments"
    static let paymentID = Column(CodingKeys.paymentID)
    static let loanID = Column(CodingKeys.loanID)
    /// What an edit can change. A Payment stays with its Loan.
    static let editedColumns = [CodingKeys]([.amount, .method, .paidAt, .note, .updatedAt]).map(\.stringValue)

    let paymentID: String
    let loanID: String
    let amount: Int64
    let method: String
    let paidAt: String
    let note: String
    let createdAt: Int64
    let updatedAt: Int64
}

extension PaymentRecord {
    init(_ payment: Payment, writtenAt epochMilliseconds: Int64) throws(DomainError) {
        paymentID = payment.id.rawValue
        loanID = payment.loanID.rawValue
        amount = try payment.amount.storedCents()
        method = payment.method.rawValue
        paidAt = payment.paidAt.databaseText
        note = payment.note
        createdAt = epochMilliseconds
        updatedAt = epochMilliseconds
    }
}

extension Payment {
    init(_ record: PaymentRecord) throws(DomainError) {
        guard let method = PaymentMethod(rawValue: record.method) else { throw DomainError.storageFailure }
        self.init(
            id: PaymentID(record.paymentID),
            loanID: LoanID(record.loanID),
            amount: try Amount(storedCents: record.amount),
            method: method,
            paidAt: try OccurredAt(databaseText: record.paidAt),
            note: record.note
        )
    }
}
