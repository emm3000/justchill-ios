import Foundation

public struct PaymentID: Hashable, Comparable, Sendable {
    @ComparedByBytes public private(set) var rawValue: String

    public init(_ rawValue: String) {
        self.rawValue = rawValue
    }

    /// One save makes as many Payments as Loans it reaches, so no pad can bring their ids.
    static func unique() -> PaymentID {
        PaymentID(UUID().uuidString)
    }

    public static func < (lhs: PaymentID, rhs: PaymentID) -> Bool {
        lhs._rawValue < rhs._rawValue
    }
}
