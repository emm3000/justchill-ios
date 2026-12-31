import CoreDomain
import Observation

@Observable
public final class WelcomeModel {
    public enum Phase {
        case deciding
        case showing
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

    public func startNoting() -> Bool {
        guard phase == .showing else { return false }
        end()
        return true
    }

    public func restoreLanded() {
        end()
    }

    private func end() {
        store.noteSeen()
        phase = .over
    }
}
