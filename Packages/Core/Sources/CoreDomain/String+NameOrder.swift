import Foundation

extension String {
    /// The order of a list of names: case and accents make no difference, and equal names go by id.
    static func isListedBefore(_ first: (name: String, id: String), _ second: (name: String, id: String)) -> Bool {
        let names = first.name.compare(second.name, options: [.caseInsensitive, .diacriticInsensitive])
        if names != .orderedSame {
            return names == .orderedAscending
        }
        return first.id < second.id
    }
}
