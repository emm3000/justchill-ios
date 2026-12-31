import GRDB

extension TableRecord {
    static var liveFilter: SQLExpression {
        Column("deletedAt") == nil
    }

    /// The rows that nobody deleted. A delete only marks the row, so that it can be undone.
    static func live() -> QueryInterfaceRequest<Self> {
        filter(liveFilter)
    }
}
