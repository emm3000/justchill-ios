public enum SnapshotRefusal: CaseIterable, Hashable, Sendable {
    case cannotBeOpened
    case tooLarge
    case empty
    case fromNewerApp
    case fromOlderApp
    case damaged
    case notSnapshot
}
