public struct DeletedMovement: Hashable, Sendable {
    public let movement: Movement
    public let version: LedgerVersion

    public init(movement: Movement, version: LedgerVersion) {
        self.movement = movement
        self.version = version
    }
}
