import CoreDomain

extension SplitPerson {
    public static func fixture(_ name: String, changedCents: Int64? = nil) throws -> SplitPerson {
        SplitPerson(person: try Person(typed: name), changedShare: try changedCents.map { try Amount(cents: $0) })
    }
}
