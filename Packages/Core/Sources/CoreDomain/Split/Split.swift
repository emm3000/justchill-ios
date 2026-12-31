import Foundation

/// A Spend paid for everyone, turned into the user's own Share and one Loan for each other Person.
/// It is a step and not a thing kept: afterwards nothing links them. `docs/product/split.md`.
public struct Split: Hashable, Sendable {
    /// The Spend as it was before.
    public let whole: Movement
    public let shares: SplitShares

    /// Refuses what breaks a rule, the first of `SplitRefusal` that applies.
    public init(of spend: Movement, among people: [SplitPerson]) throws(DomainError) {
        let shares = SplitShares(of: spend.amount, among: people)
        if let refusal = Self.refusal(of: spend, into: shares) { throw DomainError.splitRefused(refusal) }
        whole = spend
        self.shares = shares
    }
}

extension Split {
    /// What the others owe the user, everybody together.
    public var owed: Amount {
        shares.others.map(\.amount).reduce(.zero, +)
    }

    /// The Spend with only the user's Share in it. Nothing else of it changes.
    public var spend: Movement {
        var change = MovementChange()
        change.amount = shares.own
        return whole.changed(by: change)
    }

    /// One for each other Person, with a new id.
    public func loans(categoryName: String?) -> [Loan] {
        shares.others.map { share in
            Loan(
                id: LoanID(UUID().uuidString),
                direction: .lent,
                person: share.person,
                principal: share.amount,
                interest: .none,
                totalDue: share.amount,
                note: whole.splitName(categoryName: categoryName),
                lentAt: whole.occurredAt
            )
        }
    }
}
