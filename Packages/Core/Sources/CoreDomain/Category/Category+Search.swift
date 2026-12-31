import Foundation

extension [Category] {
    /// Those whose name holds `text`, ignoring case and accents, so `n` also finds `ñ`.
    public func matching(_ text: String) -> [Category] {
        let word = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !word.isEmpty else { return self }
        return filter { $0.name.range(of: word, options: [.caseInsensitive, .diacriticInsensitive]) != nil }
    }
}
