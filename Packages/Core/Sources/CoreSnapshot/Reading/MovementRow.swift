import CoreDomain

struct MovementRow: Decodable {
    private enum CodingKeys: String, CodingKey {
        case movementID = "transactionId"
        case type
        case amountCents
        case description
        case occurredAt
        case accountID = "accountId"
        case categoryID = "categoryId"
    }

    let movementID: String
    let type: String
    let amountCents: Int64
    let description: String
    let occurredAt: String
    let accountID: String
    let categoryID: Nullable<String>
}

extension Movement {
    init?(_ row: MovementRow) {
        guard
            !row.movementID.hasNUL,
            let type = MovementType(rawValue: row.type),
            let amount = Amount(fileCents: row.amountCents), amount != .zero,
            let occurredAt = OccurredAt(fileText: row.occurredAt)
        else { return nil }
        self.init(
            id: MovementID(row.movementID),
            type: type,
            amount: amount,
            description: row.description.withoutNUL,
            occurredAt: occurredAt,
            accountID: AccountID(row.accountID),
            categoryID: row.categoryID.value.map { CategoryID($0) }
        )
    }
}
