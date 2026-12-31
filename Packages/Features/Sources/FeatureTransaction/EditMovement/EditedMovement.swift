import CoreDomain

struct EditedMovement: Equatable {
    let movement: Movement
    let category: CoreDomain.Category?
    let account: Account?
}
