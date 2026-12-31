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

    /// "Diciembre"
    public var name: String {
        inSentence.capitalized
    }

    /// "Dic"
    public var shortName: String {
        String(name.prefix(Self.shortLength))
    }

    /// "diciembre", or "diciembre 2025" when it is not this year.
    public func inSentence(today: Day) -> String {
        title(today: today).lowercased()
    }

    /// "Diciembre 2026"
    public var withYear: String {
        "\(name) \(year)"
    }

    /// "Diciembre", or "Diciembre 2025" when it is not this year.
    public func title(today: Day) -> String {
        year == today.month.year ? name : withYear
    }

    /// "Dic", or "Dic 2025" when it is not this year.
    public func short(today: Day) -> String {
        year == today.month.year ? shortName : "\(shortName) \(year)"
    }
}
