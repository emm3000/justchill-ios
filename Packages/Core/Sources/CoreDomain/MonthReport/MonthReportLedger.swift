public struct MonthReportLedger: Equatable, Sendable {
    public let monthLedger: MonthLedger
    public let earlier: [Movement]
    public let categories: [Category]
    public let liveAccountIDs: Set<AccountID>

    public init(
        monthLedger: MonthLedger,
        earlier: [Movement],
        categories: [Category],
        liveAccountIDs: Set<AccountID>
    ) {
        self.monthLedger = monthLedger
        self.earlier = earlier
        self.categories = categories
        self.liveAccountIDs = liveAccountIDs
    }

    public var month: Month {
        monthLedger.month
    }

    var movements: [Movement] {
        monthLedger.comparedMovements + earlier
    }

    func liveCategoryID(of movement: Movement) -> CategoryID? {
        categories.first { $0.id == movement.categoryID }?.id
    }
}
