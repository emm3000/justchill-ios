import CoreDomain
import Foundation
import Synchronization

/// Makes files with no contents of their own, and reads whatever it was given to read.
public final class InMemorySnapshotFiles: SnapshotFiles {
    private struct State {
        var reading: Result<SnapshotReading, DomainError>
        var tableFailure: DomainError?
        var copied: [Snapshot] = []
        var makingGate: AsyncStream<Void>?
        var readingGate: AsyncStream<Void>?
    }

    private let state: Mutex<State>

    /// `reading` is the answer for any file.
    public init(reading: Result<SnapshotReading, DomainError> = .failure(.snapshotRefused(.cannotBeOpened))) {
        state = Mutex(State(reading: reading))
    }

    /// What went into each full copy.
    public var copied: [Snapshot] {
        state.withLock { $0.copied }
    }

    public func answerReads(with reading: Result<SnapshotReading, DomainError>) {
        state.withLock { $0.reading = reading }
    }

    /// No table is made from now on.
    public func failTables(with failure: DomainError) {
        state.withLock { $0.tableFailure = failure }
    }

    /// Each file made from now on waits until `gate` is finished.
    public func holdMaking(until gate: AsyncStream<Void>) {
        state.withLock { $0.makingGate = gate }
    }

    /// Each file read from now on waits until `gate` is finished. With no gate, none waits.
    public func holdReading(until gate: AsyncStream<Void>?) {
        state.withLock { $0.readingGate = gate }
    }

    public func copy(of snapshot: Snapshot, on day: Day) async -> ExportedFile {
        await waitToMake()
        state.withLock { $0.copied.append(snapshot) }
        return ExportedFile(name: "copy-\(day.month.number)-\(day.number).json", bytes: Data("copy".utf8))
    }

    public func table(of movements: [ListedMovement], on day: Day) async throws(DomainError) -> URL {
        await waitToMake()
        if let failure = state.withLock({ $0.tableFailure }) { throw failure }
        return URL(filePath: "/table-\(day.month.number)-\(day.number).csv")
    }

    public func read(from url: URL) async throws(DomainError) -> SnapshotReading {
        let (reading, gate) = state.withLock { ($0.reading, $0.readingGate) }
        await Task.yield()
        if let gate { for await _ in gate {} }
        return try reading.get()
    }

    private func waitToMake() async {
        await Task.yield()
        if let gate = state.withLock({ $0.makingGate }) { for await _ in gate {} }
    }
}
