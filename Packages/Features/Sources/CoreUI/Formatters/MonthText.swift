import CoreDomain
import Foundation

public struct MonthText: Equatable, Sendable {
    private static let names = [
        "enero", "febrero", "marzo", "abril", "mayo", "junio",
        "julio", "agosto", "septiembre", "octubre", "noviembre", "diciembre",
    ]
    private static let shortLength = 3

    public let inSentence: String
    private let year: Int

    public init(_ month: Month) {
        inSentence = Self.names[month.number - 1]
        year = month.year
    }

    public var name: String {
        inSentence.capitalized
    }

    public var shortName: String {
        String(name.prefix(Self.shortLength))
    }

    public func inSentence(today: Day) -> String {
        title(today: today).lowercased()
    }

    public var withYear: String {
        "\(name) \(year)"
    }

    public func title(today: Day) -> String {
        year == today.month.year ? name : withYear
    }

    public func short(today: Day) -> String {
        year == today.month.year ? shortName : "\(shortName) \(year)"
    }
}
