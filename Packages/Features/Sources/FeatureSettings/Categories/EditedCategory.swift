import CoreDomain

struct EditedCategory: Equatable {
    private static let firstIconID = "food"
    private static let firstColorID = CategoryColor.blue.rawValue

    let stored: CoreDomain.Category?
    let type: CategoryType
    let name: String
    let iconID: String
    let colorID: String
    private let firstName: String
    let amountToSave: Amount?

    init(newOf type: CategoryType, named firstName: String = "", saving amount: Amount? = nil, touched: TouchedValues) {
        stored = nil
        self.type = type
        self.firstName = firstName
        amountToSave = amount
        name = touched.name ?? firstName
        iconID = touched.iconID ?? Self.firstIconID
        colorID = touched.colorID ?? Self.firstColorID
    }

    init(_ stored: CoreDomain.Category, touched: TouchedValues) {
        self.stored = stored
        type = stored.type
        firstName = stored.name
        amountToSave = nil
        name = touched.name ?? stored.name
        iconID = touched.iconID ?? stored.iconID
        colorID = touched.colorID ?? stored.colorID
    }

    var hasName: Bool {
        !name.withoutOuterSpaces.isEmpty
    }

    var hasChanges: Bool {
        if let stored {
            !stored.changes(name: name, iconID: iconID, colorID: colorID).isEmpty
        } else {
            name.withoutOuterSpaces != firstName || iconID != Self.firstIconID || colorID != Self.firstColorID
        }
    }

    var canSave: Bool {
        hasName && (stored == nil || hasChanges)
    }

    func icons(matching word: String) -> [CategoryIcon] {
        let found = CategoryIcon.matching(word)
        return found.filter { $0.id == stored?.iconID } + found.filter { $0.id != stored?.iconID }
    }
}
