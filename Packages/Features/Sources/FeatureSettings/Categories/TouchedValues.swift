import CoreDomain

struct TouchedValues: Equatable {
    var name: String?
    var iconID: String?
    var colorID: String?

    mutating func follow(from stored: CoreDomain.Category, to next: CoreDomain.Category) {
        let edited = EditedCategory(stored, touched: self)
        let changes = stored.changes(name: edited.name, iconID: edited.iconID, colorID: edited.colorID)
        // With the same name as before, the space that is being typed after it stays.
        if stored.name != next.name, changes.name == nil { name = nil }
        if changes.iconID == nil { iconID = nil }
        if changes.colorID == nil { colorID = nil }
    }
}
