import Foundation

extension String {
    static func isListedBefore(_ first: (name: String, id: String), _ second: (name: String, id: String)) -> Bool {
        let names = first.name.compare(second.name, options: [.caseInsensitive, .diacriticInsensitive])
        if names != .orderedSame {
            return names == .orderedAscending
        }
        return first.id < second.id
    }
}
