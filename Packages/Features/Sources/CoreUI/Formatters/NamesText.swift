import Foundation

public struct NamesText: Equatable, Sendable {
    private static let mostWrittenWhole = 3

    public let text: String

    public init?(_ names: [String]) {
        guard let last = names.last else { return nil }
        guard names.count > 1 else {
            text = last
            return
        }
        guard names.count <= Self.mostWrittenWhole else {
            text = "\(names[0]), \(names[1]) y \(names.count - 2) más"
            return
        }
        text = "\(names.dropLast().joined(separator: ", ")) \(Self.and(before: last)) \(last)"
    }

    private static func and(before name: String) -> String {
        let letters = name.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
        let withoutH = letters.hasPrefix("h") ? letters.dropFirst() : letters[...]
        return withoutH.hasPrefix("i") && !withoutH.hasPrefix("ie") ? "e" : "y"
    }
}
