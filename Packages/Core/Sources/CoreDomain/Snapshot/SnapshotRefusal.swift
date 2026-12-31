/// Why a whole file is refused. `docs/product/copy-file.md`, "When the whole file is refused".
public enum SnapshotRefusal: CaseIterable, Hashable, Sendable {
    case cannotBeOpened
    case tooLarge
    case empty
    case fromNewerApp
    case fromOlderApp
    case damaged
    case notSnapshot
}
