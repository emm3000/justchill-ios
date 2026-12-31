import CoreDomain
import Foundation

extension ListedMovement {
    public var title: String {
        let note = movement.description.trimmingCharacters(in: .whitespacesAndNewlines)
        return note.isEmpty ? categoryName : note
    }

    public var categoryName: String {
        category.nameOrNone
    }
}
