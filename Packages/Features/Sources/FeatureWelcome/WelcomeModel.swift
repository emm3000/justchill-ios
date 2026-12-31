import CoreDomain
import Observation

/// Whether the app opens on the welcome, and what ends it. `docs/product/first-open.md`.
@Observable
public final class WelcomeModel {
    public enum Phase {
        /// The ledger is being read. There is nothing to show yet.
        case deciding
        case showing
        /// Seen, or not for this ledger. It never goes back.
        case over
    }

    public private(set) var phase: Phase
    private let store: WelcomeStore
    private let snapshots: any SnapshotRepository

    public init(store: WelcomeStore, snapshots: any SnapshotRepository) {
        self.store = store
        self.snapshots = snapshots
        phase = store.isSeen ? .over : .deciding
    }

    public func decide() async {
        guard phase == .deciding else { return }
        let isUntouched: Bool
        do {
            isUntouched = try await snapshots.ledger().isUntouched
        } catch {
            guard !Task.isCancelled, phase == .deciding else { return }
            // Inicio reads by itself, and says what it could not read.
            phase = .over
            return
        }
        guard phase == .deciding else { return }
        if isUntouched {
            phase = .showing
        } else {
            end()
        }
    }

    /// "Anotar mi primer gasto". True when the pad has to open, so a second quick tap opens nothing.
    public func startNoting() -> Bool {
        guard phase == .showing else { return false }
        end()
        return true
    }

    /// A Restore landed, whichever page asked for it.
    public func restoreLanded() {
        end()
    }

    private func end() {
        store.noteSeen()
        phase = .over
    }
}
