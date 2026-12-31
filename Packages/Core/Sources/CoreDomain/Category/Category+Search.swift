import Foundation

extension [Category] {
    public func matching(_ text: String) -> [Category] {
        let word = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !word.isEmpty else { return self }
        return filter { $0.name.range(of: word, options: [.caseInsensitive, .diacriticInsensitive]) != nil }
    }
}
