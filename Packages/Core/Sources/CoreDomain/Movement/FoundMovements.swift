public struct FoundMovements: Equatable, Sendable {
    public static let most = 200

    public let filter: MovementFilter
    public let categories: [Category]
    public let months: [FoundMonth]
    public let total: FoundTotal?
    public let leavesOutOlder: Bool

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

public struct FoundMonth: Equatable, Sendable {
    public enum Total: Equatable, Sendable {
        case spent(Amount)
        case cameIn(Amount)
    }

    public let month: Month
    public let movements: [ListedMovement]
    public let leavesOutOlder: Bool

    public var total: Total {
        let movements = movements.map(\.movement)
        return movements.contains { $0.type == .spend }
            ? .spent(movements.total(of: .spend)) : .cameIn(movements.total(of: .income))
    }
}

public enum FoundTotal: Equatable, Sendable {
    case spent(Amount)
    case cameIn(Amount)
    case both(spent: Amount, cameIn: Amount)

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
