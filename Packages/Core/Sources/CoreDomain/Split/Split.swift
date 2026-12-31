import Foundation

public struct Split: Hashable, Sendable {
    public let originalSpend: Movement
    public let shares: SplitShares

    public init(of spend: Movement, among people: [SplitPerson]) throws(DomainError) {
        let shares = SplitShares(of: spend.amount, among: people)
        if let refusal = Self.refusal(of: spend, into: shares) { throw DomainError.splitRefused(refusal) }
        originalSpend = spend
        self.shares = shares
    }
}

extension Split {
    public var owed: Amount {
        shares.others.map(\.amount).reduce(.zero, +)
    }

    public var reducedSpend: Movement {
        var change = MovementChange()
        change.amount = shares.own
        return originalSpend.changed(by: change)
    }

    public func loans(liveCategoryName: String?) -> [Loan] {
        shares.others.map { share in
            Loan(
                id: LoanID(UUID().uuidString),
                direction: .lent,
                person: share.person,
                principal: share.amount,
                interest: .none,
                totalDue: share.amount,
                note: originalSpend.splitName(liveCategoryName: liveCategoryName),
                lentAt: originalSpend.occurredAt
            )
        }
    }
}
