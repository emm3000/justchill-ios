/// A Month's Spend against the one of the Month before, or against its limit.
public enum MonthlyComparison: Equatable, Sendable {
    case more(Amount)
    case less(Amount)
    case same

    init(spend: Amount, against other: Amount) {
        if spend > other {
            self = .more(Amount(validCents: spend.cents - other.cents))
        } else if spend < other {
            self = .less(Amount(validCents: other.cents - spend.cents))
        } else {
            self = .same
        }
    }
}
