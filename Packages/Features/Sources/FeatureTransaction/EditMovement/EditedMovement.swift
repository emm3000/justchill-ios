import CoreDomain

/// A stored Movement with what the person changed over it: what its page shows.
struct EditedMovement: Equatable {
    let movement: Movement
    /// Nil when the Movement is Uncategorized or its Category was deleted.
    let category: CoreDomain.Category?
    /// Nil when its Account was deleted.
    let account: Account?
}
