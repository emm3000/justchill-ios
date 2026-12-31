/// A Month's Spend against the one of the Month before.
public enum MonthlyComparison: Equatable, Sendable {
    case more(Amount)
    case less(Amount)
    case same

    init(spend: Amount, before: Amount) {
        if spend > before {
            self = .more(Amount(validCents: spend.cents - before.cents))
        } else if spend < before {
            self = .less(Amount(validCents: before.cents - spend.cents))
        } else {
            self = .same
        }
    }
}
