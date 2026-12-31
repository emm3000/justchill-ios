/// What came into a Month and what is left of it. A Month with no Income has none.
public struct MonthEarnings: Equatable, Sendable {
    public let income: Amount
    public let net: Net

    init?(_ movements: [Movement]) {
        guard movements.contains(where: { $0.type == .income }) else { return nil }
        income = movements.total(of: .income)
        net = Net(income: income, spend: movements.total(of: .spend))
    }
}
