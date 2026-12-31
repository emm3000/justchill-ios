/// What is read about a Month for Resumen and for the page of a Category, all of it from the same moment.
public struct MonthReportLedger: Equatable, Sendable {
    public let monthLedger: MonthLedger
    /// The Movements of the last Months that come before the two of `monthLedger`, in no order.
    public let earlier: [Movement]
    public let limitChanges: [MonthlyLimitChange]
    /// The live ones.
    public let categories: [Category]
    public let liveAccountIDs: Set<AccountID>

    public init(
        monthLedger: MonthLedger,
        earlier: [Movement],
        limitChanges: [MonthlyLimitChange],
        categories: [Category],
        liveAccountIDs: Set<AccountID>
    ) {
        self.monthLedger = monthLedger
        self.earlier = earlier
        self.limitChanges = limitChanges
        self.categories = categories
        self.liveAccountIDs = liveAccountIDs
    }

    public var month: Month {
        monthLedger.month
    }

    /// The Movements of all the last Months.
    var movements: [Movement] {
        monthLedger.comparedMovements + earlier
    }

    /// Nil when the Movement is Uncategorized or its Category was deleted.
    func liveCategoryID(of movement: Movement) -> CategoryID? {
        categories.first { $0.id == movement.categoryID }?.id
    }
}
