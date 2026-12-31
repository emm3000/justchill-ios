import CoreDomain
import GRDB

extension CategoryList {
    init(reading db: Database) throws {
        let categories = try CategoryRecord.live().fetchAll(db).map { try CoreDomain.Category($0) }
        let counted = try categories.map { category in
            let movements = try MovementRecord.live()
                .filter(MovementRecord.categoryID == category.id.rawValue)
                .fetchCount(db)
            return CountedCategory(category: category, movements: movements)
        }
        let liveIDs = categories.map(\.id.rawValue)
        let uncategorizedSpends = try MovementRecord.live()
            .filter(Column(MovementRecord.CodingKeys.type) == MovementType.spend.rawValue)
            .filter(MovementRecord.categoryID == nil || !liveIDs.contains(MovementRecord.categoryID))
            .fetchCount(db)
        self.init(categories: counted.inListOrder(), uncategorizedSpends: uncategorizedSpends)
    }
}
