import CoreDomain

extension TypedAmount {
    public var spokenText: String {
        guard !shown.isEmpty else { return "Sin monto" }
        guard shown.hasSuffix(".") else { return "S/ \(shown)" }
        return "S/ \(shown.dropLast()), punto"
    }
}
