public struct Interest: Hashable, Sendable {
    public static let none = Interest(stored: 0)

    private static let allowedBasisPoints = 0...10_000
    private static let basisPointsInPercent = 100
    private static let basisPointsInWhole: Int64 = 10_000

    public let basisPoints: Int

    public init?(basisPoints: Int) {
        guard Self.allowedBasisPoints.contains(basisPoints) else { return nil }
        self.init(stored: basisPoints)
    }

    public init(stored basisPoints: Int) {
        self.basisPoints = basisPoints
    }

    public var percentage: String {
        let whole = basisPoints / Self.basisPointsInPercent
        let hundredths = basisPoints % Self.basisPointsInPercent
        guard hundredths > 0 else { return "\(whole)" }
        guard hundredths.isMultiple(of: 10) else { return "\(whole).\(hundredths < 10 ? "0" : "")\(hundredths)" }
        return "\(whole).\(hundredths / 10)"
    }

    public func totalDue(on principal: Amount) throws(DomainError) -> Amount {
        guard Self.allowedBasisPoints.contains(basisPoints) else { throw DomainError.interestOutOfRange }
        let charge = (principal.cents * Int64(basisPoints) + Self.basisPointsInWhole / 2) / Self.basisPointsInWhole
        return principal + Amount(validCents: charge)
    }
}
