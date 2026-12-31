public struct Month: Hashable, Comparable, Sendable {
    static let longestLength = 31
    private static let numbersInYear: ClosedRange<Int> = 1...12

    public let year: Int
    public let number: Int

    public init(year: Int, month: Int) throws(DomainError) {
        guard Month.numbersInYear.contains(month) else { throw DomainError.impossibleMonth(year: year, month: month) }
        self.init(validYear: year, validNumber: month)
    }

    init(validYear: Int, validNumber: Int) {
        year = validYear
        number = validNumber
    }

    public var start: OccurredAt {
        OccurredAt(month: self, day: 1, hour: 0, minute: 0, second: 0)
    }

    public var previous: Month {
        guard number > Month.numbersInYear.lowerBound else {
            return Month(validYear: year - 1, validNumber: Month.numbersInYear.upperBound)
        }
        return Month(validYear: year, validNumber: number - 1)
    }

    public var next: Month {
        guard number < Month.numbersInYear.upperBound else {
            return Month(validYear: year + 1, validNumber: Month.numbersInYear.lowerBound)
        }
        return Month(validYear: year, validNumber: number + 1)
    }

    /// From the day after its last one.
    public func isClosed(on today: Day) -> Bool {
        self < today.month
    }

    /// How many days it has.
    var length: Int {
        switch number {
        case 2: isInLeapYear ? 29 : 28
        case 4, 6, 9, 11: 30
        default: Month.longestLength
        }
    }

    private var isInLeapYear: Bool {
        year.isMultiple(of: 4) && !year.isMultiple(of: 100) || year.isMultiple(of: 400)
    }

    public static func < (lhs: Month, rhs: Month) -> Bool {
        (lhs.year, lhs.number) < (rhs.year, rhs.number)
    }
}
