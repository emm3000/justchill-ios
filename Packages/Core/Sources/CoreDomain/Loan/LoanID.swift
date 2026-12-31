public struct LoanID: Hashable, Comparable, Sendable {
    public let rawValue: String

    public init(_ rawValue: String) {
        self.rawValue = rawValue
    }

    public static func < (lhs: LoanID, rhs: LoanID) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}
