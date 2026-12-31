import CoreDomain

extension Category? {
    public var nameOrNone: String {
        self?.name ?? "Sin categoría"
    }
}
