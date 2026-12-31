/// A flat percentage of the Principal. It never grows with time.
public struct Interest: Hashable, Sendable {
    public static let none = Interest(stored: 0)

    private static let allowedBasisPoints = 0...10_000
    private static let basisPointsInPercent = 100
    private static let basisPointsInWhole: Int64 = 10_000

    /// The percentage times 100, so 7.5% is 750.
    public let basisPoints: Int

    /// Nil outside 0% to 100%.
    public init?(basisPoints: Int) {
        guard Self.allowedBasisPoints.contains(basisPoints) else { return nil }
        self.init(stored: basisPoints)
    }

    /// The Interest of a stored row, as it was. A copy can bring one out of range.
    public init(stored basisPoints: Int) {
        self.basisPoints = basisPoints
    }

    /// The percentage with no zeros at the end and no sign: "7.5".
    public var percentage: String {
        let whole = basisPoints / Self.basisPointsInPercent
        let hundredths = basisPoints % Self.basisPointsInPercent
        guard hundredths > 0 else { return "\(whole)" }
        guard hundredths.isMultiple(of: 10) else { return "\(whole).\(hundredths < 10 ? "0" : "")\(hundredths)" }
        return "\(whole).\(hundredths / 10)"
    }

    /// Principal plus Interest, rounded to the cent with halves up.
    public func totalDue(on principal: Amount) throws(DomainError) -> Amount {
        guard Self.allowedBasisPoints.contains(basisPoints) else { throw DomainError.interestOutOfRange }
        let charge = (principal.cents * Int64(basisPoints) + Self.basisPointsInWhole / 2) / Self.basisPointsInWhole
        return principal + Amount(validCents: charge)
    }
}
