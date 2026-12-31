public struct CategoryChanges: Hashable, Sendable {
    public let name: String?
    public let iconID: String?
    public let colorID: String?

    public init(name: String? = nil, iconID: String? = nil, colorID: String? = nil) {
        self.name = name
        self.iconID = iconID
        self.colorID = colorID
    }

    public var isEmpty: Bool {
        name == nil && iconID == nil && colorID == nil
    }
}
