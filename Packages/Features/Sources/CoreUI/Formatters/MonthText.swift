import CoreDomain
import Foundation

/// The name of a Month, with no year.
public struct MonthText: Equatable, Sendable {
    private static let names = [
        "enero", "febrero", "marzo", "abril", "mayo", "junio",
        "julio", "agosto", "septiembre", "octubre", "noviembre", "diciembre",
    ]

    /// "diciembre"
    public let inSentence: String

    public init(_ month: Month) {
        inSentence = Self.names[month.number - 1]
    }

    /// "Diciembre"
    public var title: String {
        inSentence.capitalized
    }
}
