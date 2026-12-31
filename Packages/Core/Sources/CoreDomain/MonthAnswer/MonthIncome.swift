/// What came into a Month and what is left of it. A Month with no Income has none.
public struct MonthIncome: Equatable, Sendable {
    public let total: Amount
    public let net: Net

    init?(_ movements: [Movement]) {
        guard movements.contains(where: { $0.type == .income }) else { return nil }
        total = movements.total(of: .income)
        net = Net(income: total, spend: movements.total(of: .spend))
    }
}
