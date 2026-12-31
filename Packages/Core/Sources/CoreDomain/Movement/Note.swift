import Foundation

/// What a person adds to a Movement. `docs/product/amount-pad.md`, "Note".
public struct Note: Hashable, Sendable {
    public static let longestLength = 120
    public static let none = Note(validText: "")

    public let text: String

    public init?(_ typed: String) {
        guard typed.count <= Self.longestLength else { return nil }
        text = typed.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private init(validText: String) {
        text = validText
    }
}
