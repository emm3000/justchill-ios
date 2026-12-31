/// Income minus Spend for one Month. An Amount is never negative, so the sign is the case.
public enum Net: Equatable, Sendable {
    case positive(Amount)
    case zero
    case negative(Amount)

    init(income: Amount, spend: Amount) {
        if income > spend {
            self = .positive(Amount(validCents: income.cents - spend.cents))
        } else if income < spend {
            self = .negative(Amount(validCents: spend.cents - income.cents))
        } else {
            self = .zero
        }
    }
}
