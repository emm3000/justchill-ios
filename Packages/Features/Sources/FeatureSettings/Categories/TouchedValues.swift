import CoreDomain

/// What the person typed or picked on the page of a Category. Nil is a value nobody touched.
struct TouchedValues: Equatable {
    var name: String?
    var iconID: String?
    var colorID: String?

    /// `stored` is about to become `next`. What was put back by hand counts as not touched, and takes the new value.
    mutating func follow(from stored: CoreDomain.Category, to next: CoreDomain.Category) {
        let edited = EditedCategory(stored, touched: self)
        let changes = stored.changes(name: edited.name, iconID: edited.iconID, colorID: edited.colorID)
        // With the same name as before, the space that is being typed after it stays.
        if stored.name != next.name, changes.name == nil { name = nil }
        if changes.iconID == nil { iconID = nil }
        if changes.colorID == nil { colorID = nil }
    }
}
