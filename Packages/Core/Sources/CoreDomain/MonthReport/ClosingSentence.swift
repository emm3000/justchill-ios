public enum ClosingSentence: Equatable, Sendable {
    case spentMore(Amount)
    case spentAll
    case ofEveryHundred(spent: Int, kept: Int)
}

extension ClosingSentence {
    init(_ income: MonthIncome, spend: Amount) {
        switch income.net {
        case .negative(let over):
            self = .spentMore(over)
        case .zero:
            self = .spentAll
        case .positive:
            let spent = ClosingSentence.ofEveryHundred(spend, outOf: income.total)
            self = .ofEveryHundred(spent: spent, kept: 100 - spent)
        }
    }

    private static func ofEveryHundred(_ spend: Amount, outOf income: Amount) -> Int {
        guard spend > .zero else { return 0 }
        let rounded = (Int128(spend.cents) * 200 + Int128(income.cents)) / (Int128(income.cents) * 2)
        return min(max(Int(rounded), 1), 99)
    }
}
