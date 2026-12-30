public struct GetMonthSpendUseCase: Sendable {
    private let movements: any MovementRepository

    public init(movements: any MovementRepository) {
        self.movements = movements
    }

    public func callAsFunction(_ month: Month) -> any AsyncSequence<Amount, DomainError> {
        spendTotals(of: movements.movements(in: month))
    }

    private func spendTotals<MonthMovements: AsyncSequence<[Movement], DomainError>>(
        of monthMovements: MonthMovements
    ) -> any AsyncSequence<Amount, DomainError> {
        monthMovements.map { (movements: [Movement]) -> Amount in movements.spendTotal }
    }
}

extension [Movement] {
    fileprivate var spendTotal: Amount {
        filter { (movement: Movement) -> Bool in movement.type == .spend }
            .reduce(Amount.zero) { (total: Amount, movement: Movement) -> Amount in total + movement.amount }
    }
}
