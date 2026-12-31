import CoreDomain

/// What the page of a new Category opens with, from the pad or from the page of a Movement.
public struct NewCategory: Hashable {
    public let type: CategoryType
    /// The word that was searched. Nil when it cannot be created.
    public let name: String?
    /// What the pad saves in it once it is created. Nil when nothing will be saved.
    public let amount: Amount?
}
