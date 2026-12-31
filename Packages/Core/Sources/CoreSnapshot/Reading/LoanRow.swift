import CoreDomain

struct LoanRow: Decodable {
    private enum CodingKeys: String, CodingKey {
        case loanID = "loanId"
        case personName
        case personKey
        case principalCents
        case interestBasisPoints = "interestBps"
        case totalDueCents
        case note
        case lentAt
        case direction
    }

    let loanID: String
    let personName: String
    let personKey: String
    let principalCents: Int64
    let interestBasisPoints: Int32
    let totalDueCents: Int64
    let note: String
    let lentAt: String
    /// Decoded as one of its words, so any other makes the whole file damaged, as in Android.
    let direction: LoanDirection
}

extension LoanDirection: Decodable {}

extension Loan {
    init?(_ row: LoanRow) {
        guard
            !row.loanID.hasNUL,
            let principal = Amount(fileCents: row.principalCents), principal != .zero,
            let totalDue = Amount(fileCents: row.totalDueCents), totalDue != .zero,
            let lentAt = OccurredAt(fileText: row.lentAt)
        else { return nil }
        self.init(
            id: LoanID(row.loanID),
            direction: row.direction,
            person: Person(name: row.personName.withoutNUL, key: PersonKey(stored: row.personKey.withoutNUL)),
            principal: principal,
            interest: Interest(stored: Int(row.interestBasisPoints)),
            totalDue: totalDue,
            note: row.note.withoutNUL,
            lentAt: lentAt
        )
    }
}
