import Foundation

extension String {
    func isSameName(as other: String) -> Bool {
        nameKey == other.nameKey
    }

    private var nameKey: String {
        withoutOuterSpaces
            .precomposedStringWithCanonicalMapping
            .lowercased()
            .split(separator: "ñ", omittingEmptySubsequences: false)
            .map { $0.folding(options: .diacriticInsensitive, locale: nil) }
            .joined(separator: "ñ")
    }
}
