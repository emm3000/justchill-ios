import CoreDomain
import Foundation
import GRDB

struct LoanRecord: Codable, FetchableRecord, PersistableRecord {
    enum CodingKeys: String, CodingKey {
        case loanID = "loanId"
        case direction
        case personName
        case personKey
        case principal
        case interestBasisPoints = "interestBps"
        case totalDue
        case note
        case lentAt
        case createdAt
        case updatedAt
    }

    static let databaseTableName = "loans"
    static let loanID = Column(CodingKeys.loanID)
    static let personKey = Column(CodingKeys.personKey)
    /// What an edit can change. The direction and `createdAt` never do.
    static let editedColumns = [CodingKeys]([
        .personName, .personKey, .principal, .interestBasisPoints, .totalDue, .note, .lentAt, .updatedAt,
    ]).map(\.stringValue)

    let loanID: String
    let direction: String
    let personName: String
    let personKey: String
    let principal: Int64
    let interestBasisPoints: Int
    let totalDue: Int64
    let note: String
    let lentAt: String
    let createdAt: Int64
    let updatedAt: Int64
}

extension LoanRecord {
    init(_ loan: Loan, writtenAt epochMilliseconds: Int64) throws(DomainError) {
        loanID = loan.id.rawValue
        direction = loan.direction.rawValue
        personName = loan.person.name
        personKey = loan.person.key.rawValue
        principal = try loan.principal.storedCents()
        interestBasisPoints = loan.interest.basisPoints
        totalDue = try loan.totalDue.storedCents()
        note = loan.note
        lentAt = loan.lentAt.databaseText
        createdAt = epochMilliseconds
        updatedAt = epochMilliseconds
    }
}

extension Loan {
    init(_ record: LoanRecord) throws(DomainError) {
        guard let direction = LoanDirection(rawValue: record.direction) else { throw DomainError.storageFailure }
        self.init(
            id: LoanID(record.loanID),
            direction: direction,
            person: Person(name: record.personName, key: PersonKey(stored: record.personKey)),
            principal: try Amount(storedCents: record.principal),
            interest: Interest(stored: record.interestBasisPoints),
            totalDue: try Amount(storedCents: record.totalDue),
            note: record.note,
            lentAt: try OccurredAt(databaseText: record.lentAt)
        )
    }
}
