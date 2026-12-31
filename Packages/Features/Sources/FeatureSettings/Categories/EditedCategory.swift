import CoreDomain

/// A Category with what the person typed and picked over it: what its page shows.
struct EditedCategory: Equatable {
    /// What a new one starts with.
    private static let firstIconID = "food"
    private static let firstColorID = CategoryColor.blue.rawValue

    /// Nil for a new one.
    let stored: CoreDomain.Category?
    let type: CategoryType
    /// As typed, with the spaces at its ends.
    let name: String
    let iconID: String
    let colorID: String
    /// The name a new one came with, from a search. Empty when it came with none.
    private let firstName: String
    /// What creating it also saves, when it was opened from a pad with an Amount.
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

    /// What leaving the page would lose.
    var hasChanges: Bool {
        if let stored {
            !stored.changes(name: name, iconID: iconID, colorID: colorID).isEmpty
        } else {
            name.withoutOuterSpaces != firstName || iconID != Self.firstIconID || colorID != Self.firstColorID
        }
    }

    /// A new one needs only a name: it can be created with the icon and the colour it starts with.
    var canSave: Bool {
        hasName && (stored == nil || hasChanges)
    }

    /// Those that the search finds, with the stored one first.
    func icons(matching word: String) -> [CategoryIcon] {
        let found = CategoryIcon.matching(word)
        return found.filter { $0.id == stored?.iconID } + found.filter { $0.id != stored?.iconID }
    }
}
