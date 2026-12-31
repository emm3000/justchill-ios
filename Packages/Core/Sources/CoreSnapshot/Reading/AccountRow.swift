import CoreDomain

struct AccountRow: Decodable {
    private enum CodingKeys: String, CodingKey {
        case accountID = "accountId"
        case name
        case type
        case currency
    }

    let accountID: String
    let name: String
    let type: String

    init(from decoder: any Decoder) throws {
        let names = try decoder.container(keyedBy: CodingKeys.self)
        accountID = try names.decode(String.self, forKey: .accountID)
        name = try names.decode(String.self, forKey: .name)
        type = try names.decode(String.self, forKey: .type)
        // The ledger is in soles only, so its value is not used. It can be missing, but not be anything but a text.
        if names.contains(.currency) {
            _ = try names.decode(String.self, forKey: .currency)
        }
    }
}

extension Account {
    /// An unknown type lands as a Bank: losing the Account would take its Movements with it.
    init?(_ row: AccountRow) {
        guard !row.accountID.hasNUL else { return nil }
        self.init(
            id: AccountID(row.accountID), name: row.name.withoutNUL, type: AccountType(rawValue: row.type) ?? .bank)
    }
}
