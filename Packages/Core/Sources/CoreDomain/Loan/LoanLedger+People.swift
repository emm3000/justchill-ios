extension LoanLedger {
    public func total(_ direction: LoanDirection) -> Amount? {
        let open = people(owing: direction).compactMap(\.balance.open)
        return open.isEmpty ? nil : open.reduce(.zero, +)
    }

    public func people(owing direction: LoanDirection) -> [PersonLoans] {
        people(direction).filter { $0.balance.open != nil }.sorted { $0.goesBefore($1) }
    }

    public var settledPeople: [PersonLoans] {
        let lent = people(.lent)
        let borrowed = people(.borrowed)
        let keys = Set((lent + borrowed).map(\.person.key))
        return keys.compactMap { key in
            let lent = lent.first { $0.person.key == key }
            let borrowed = borrowed.first { $0.person.key == key }
            guard lent?.balance.open == nil, borrowed?.balance.open == nil else { return nil }
            guard let lent else { return borrowed }
            guard let borrowed, lent.finishedOnEarlierDay(than: borrowed) else { return lent }
            return borrowed
        }
        .sorted { $0.goesBefore($1) }
    }

    public func offered(for direction: LoanDirection, first: Person? = nil) -> [Person] {
        let chosen = people(direction).sorted { $0.goesBefore($1) }
        let chosenKeys = Set(chosen.map(\.person.key))
        let rest = people(direction.opposite)
            .filter { !chosenKeys.contains($0.person.key) }
            .sorted { $0.goesBefore($1) }
        let known = (chosen + rest).map(\.person).filter { !$0.isUser }
        guard let first, !first.isUser else { return known }
        return [person(first.key) ?? first] + known.filter { $0.key != first.key }
    }

    private func people(_ direction: LoanDirection) -> [PersonLoans] {
        let keys = Set(loans.filter { $0.loan.direction == direction }.map(\.loan.person.key))
        return keys.compactMap { loans(with: $0, direction) }
    }
}

extension LoanDirection {
    public var opposite: LoanDirection {
        switch self {
        case .lent: .borrowed
        case .borrowed: .lent
        }
    }
}

extension PersonLoans {
    fileprivate func goesBefore(_ other: PersonLoans) -> Bool {
        let left = balance.open ?? .zero
        let otherLeft = other.balance.open ?? .zero
        if left != otherLeft { return left > otherLeft }
        if finishedAt != other.finishedAt { return other.finishedAt.isEarlier(than: finishedAt) }
        return person.key < other.person.key
    }

    fileprivate func finishedOnEarlierDay(than other: PersonLoans) -> Bool {
        finishedAt.map { Day($0) }.isEarlier(than: other.finishedAt.map { Day($0) })
    }
}

extension Optional where Wrapped: Comparable {
    fileprivate func isEarlier(than other: Wrapped?) -> Bool {
        guard let other else { return false }
        guard let self else { return true }
        return self < other
    }
}
