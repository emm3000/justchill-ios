/// The colours a Category can have, in the order they are offered. Its name is what is stored.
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

    /// A name that is not one of these is shown as gray. It stays stored as it is.
    public init(colorID: String) {
        self = CategoryColor(rawValue: colorID) ?? .gray
    }
}
