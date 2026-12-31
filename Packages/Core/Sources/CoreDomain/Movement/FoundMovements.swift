/// What a Filter finds in the whole ledger, all of it from the same moment. `docs/product/search.md`.
public struct FoundMovements: Equatable, Sendable {
    /// The most that are shown. The summary says when older ones were left out.
    public static let most = 200

    /// The one that was applied: a chosen Category that was deleted is no longer in it.
    public let filter: MovementFilter
    /// Those of the filter, in no order.
    public let categories: [Category]
    /// Latest first.
    public let months: [FoundMonth]
    /// Nil when nothing was found.
    public let total: FoundTotal?
    public let leavesOutOlder: Bool

    /// `ledger` holds every live Movement, in any order.
    public init(by filter: MovementFilter, in ledger: [ListedMovement], liveCategories: [Category]) {
        let filter = filter.keeping(liveCategories)
        let passing = ledger.filter(filter.lets).sorted { $0.movement.isShownBefore($1.movement) }
        let shown = passing.prefix(Self.most)
        let latestLeftOut = passing.dropFirst(Self.most).first?.movement
        self.filter = filter
        categories = liveCategories.filter { filter.categoryIDs.contains($0.id) }
        months = Dictionary(grouping: shown, by: \.movement.occurredAt.month)
            .sorted { $0.key > $1.key }
            .map { month, movements in
                FoundMonth(
                    month: month, movements: movements,
                    leavesOutOlder: latestLeftOut?.occurredAt.month == month)
            }
        total = FoundTotal(of: shown.map(\.movement))
        leavesOutOlder = latestLeftOut != nil
    }

    public var count: Int {
        months.reduce(0) { $0 + $1.movements.count }
    }
}

/// What was found in one Month.
public struct FoundMonth: Equatable, Sendable {
    public enum Total: Equatable, Sendable {
        case spent(Amount)
        case cameIn(Amount)
    }

    public let month: Month
    /// In the order they are shown.
    public let movements: [ListedMovement]
    /// More of this same Month passed, and did not fit.
    public let leavesOutOlder: Bool

    /// What was spent, or what came in when nothing found was a Spend.
    public var total: Total {
        let movements = movements.map(\.movement)
        return movements.contains { $0.type == .spend }
            ? .spent(movements.total(of: .spend)) : .cameIn(movements.total(of: .income))
    }
}

/// Spends and Incomes added up apart. They are never subtracted.
public enum FoundTotal: Equatable, Sendable {
    case spent(Amount)
    case cameIn(Amount)
    case both(spent: Amount, cameIn: Amount)

    /// Nil with no Movement.
    init?(of movements: [Movement]) {
        let types = Set(movements.map(\.type))
        let spent = movements.total(of: .spend)
        let cameIn = movements.total(of: .income)
        switch (types.contains(.spend), types.contains(.income)) {
        case (false, false): return nil
        case (true, false): self = .spent(spent)
        case (false, true): self = .cameIn(cameIn)
        case (true, true): self = .both(spent: spent, cameIn: cameIn)
        }
    }
}
