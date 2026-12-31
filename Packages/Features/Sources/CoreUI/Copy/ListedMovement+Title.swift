import CoreDomain
import Foundation

extension ListedMovement {
    /// What the person wrote, or the Category with no note.
    public var title: String {
        let note = movement.description.trimmingCharacters(in: .whitespacesAndNewlines)
        return note.isEmpty ? categoryName : note
    }

    public var categoryName: String {
        category?.name ?? "Sin categoría"
    }
}
