/// The lists of Deudas, and who the pads offer.
extension LoanLedger {
    /// What is open in one direction, everybody together. Nil with nothing open.
    public func total(_ direction: LoanDirection) -> Amount? {
        let open = people(owing: direction).compactMap(\.balance.open)
        return open.isEmpty ? nil : open.reduce(.zero, +)
    }

    /// The people with something left in this direction, the most left first.
    public func people(owing direction: LoanDirection) -> [PersonLoans] {
        people(direction).filter { $0.balance.open != nil }.sorted { $0.goesBefore($1) }
    }

    /// "Al día": the people with nothing open in either direction, the one who finished last first.
    /// Each is one row, the direction that finished last, or `lent` if both ended the same day.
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

    /// Everybody with a live Loan, once each: first those with one in this direction, then the rest.
    /// `first` is the Person of a debt that "Deshacer" brought back, also when no Loan is left with them.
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
    /// The most left first, then those already paid, the last to finish first and those with no Payment at the end.
    /// On a tie, by Person key.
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
    /// Nil is earlier than any other.
    fileprivate func isEarlier(than other: Wrapped?) -> Bool {
        guard let other else { return false }
        guard let self else { return true }
        return self < other
    }
}
