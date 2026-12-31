import Foundation

/// What a person adds to a Movement. `docs/product/amount-pad.md`, "Note".
public struct Note: Hashable, Sendable {
    public static let longestLength = 120
    public static let none = Note(validText: "")

    public let text: String

    public init?(_ typed: String) {
        guard typed.count <= Self.longestLength else { return nil }
        self.init(trimming: typed)
    }

    /// Takes also a text over the limit when it is shorter than `previous`, because a copy can bring a longer note and
    /// a person has to be able to shorten it.
    public init?(_ typed: String, replacing previous: String) {
        guard typed.count <= Self.longestLength || typed.count < previous.count else { return nil }
        self.init(trimming: typed)
    }

    /// `typed` without the line breaks that `previous` did not have: a person cannot type one, but a copy can bring some.
    public static func withoutTypedLineBreaks(_ typed: String, replacing previous: String) -> String {
        var characters = Array(typed)
        // Last first, so taking one out does not move the ones still to come.
        for case .insert(let offset, let character, _) in typed.difference(from: previous).insertions.reversed()
        where character.isNewline {
            characters.remove(at: offset)
        }
        return String(characters)
    }

    private init(trimming typed: String) {
        text = typed.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private init(validText: String) {
        text = validText
    }
}
