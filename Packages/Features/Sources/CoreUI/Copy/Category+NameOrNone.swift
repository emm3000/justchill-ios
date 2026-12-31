import CoreDomain

extension Category? {
    /// Its name, or "Sin categoría" for a Movement with none.
    public var nameOrNone: String {
        self?.name ?? "Sin categoría"
    }
}
