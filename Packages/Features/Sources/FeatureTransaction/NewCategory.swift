import CoreDomain

public struct NewCategory: Hashable {
    public let type: CategoryType
    public let name: String?
    public let amount: Amount?
}
