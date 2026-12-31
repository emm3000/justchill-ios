import CoreDomain
import Foundation

/// The name of a Month, as each place of the app writes it.
public struct MonthText: Equatable, Sendable {
    private static let names = [
        "enero", "febrero", "marzo", "abril", "mayo", "junio",
        "julio", "agosto", "septiembre", "octubre", "noviembre", "diciembre",
    ]
    private static let shortLength = 3

    /// "diciembre"
    public let inSentence: String
    private let year: Int

    public init(_ month: Month) {
        inSentence = Self.names[month.number - 1]
        year = month.year
    }

    /// "Diciembre 2026"
    public var withYear: String {
        "\(inSentence.capitalized) \(year)"
    }

    /// "Diciembre", or "Diciembre 2025" when it is not this year.
    public func title(today: Day) -> String {
        year == today.month.year ? inSentence.capitalized : withYear
    }

    /// "Dic", or "Dic 2025" when it is not this year.
    public func short(today: Day) -> String {
        let name = inSentence.capitalized.prefix(Self.shortLength)
        return year == today.month.year ? "\(name)" : "\(name) \(year)"
    }
}
