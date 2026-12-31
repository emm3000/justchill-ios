import CoreDomain

extension SplitPerson {
    /// With `cents`, their Share was changed by hand.
    public static func fixture(_ name: String, cents: Int64? = nil) throws -> SplitPerson {
        SplitPerson(person: try Person(typed: name), changedShare: try cents.map { try Amount(cents: $0) })
    }
}
