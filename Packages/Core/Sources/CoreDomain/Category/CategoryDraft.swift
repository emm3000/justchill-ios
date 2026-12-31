/// What the page of a new Category collects.
public struct CategoryDraft: Hashable, Sendable {
    public let name: String
    public let iconID: String
    public let colorID: String
    public let type: CategoryType

    public init(name: String, iconID: String, colorID: String, type: CategoryType) {
        self.name = name
        self.iconID = iconID
        self.colorID = colorID
        self.type = type
    }
}
