public enum LeftToSpend: Equatable, Sendable {
    case left(Amount)
    case over(Amount)

    init(limit: Amount, spend: Amount) {
        if spend > limit {
            self = .over(Amount(validCents: spend.cents - limit.cents))
        } else {
            self = .left(Amount(validCents: limit.cents - spend.cents))
        }
    }
}
