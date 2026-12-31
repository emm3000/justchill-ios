public enum CategoryColor: String, CaseIterable, Hashable, Sendable {
    case red
    case orange
    case yellow
    case green
    case teal
    case blue
    case purple
    case pink
    case brown
    case gray

    public init(colorID: String) {
        self = CategoryColor(rawValue: colorID) ?? .gray
    }
}
