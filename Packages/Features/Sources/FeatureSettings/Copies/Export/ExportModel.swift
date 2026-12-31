import CoreDomain
import Foundation
import Observation

/// Makes the full copy and the table for a spreadsheet, one at a time, and remembers when a copy was last saved.
/// One lives as long as the app: a file goes on being made when Ajustes is left. `docs/product/copies.md`.
@Observable
public final class ExportModel {
    enum Phase: Equatable {
        case idle
        /// Abandoned when the person left the page meanwhile.
        case making(isAbandoned: Bool)
        /// The system's dialog asks where this copy goes.
        case placing(ExportedFile)
        /// The system's share sheet has this table.
        case sharing(URL)
    }

    /// Why there is no file, or why no other can be made.
    enum Answer: Equatable {
        case copyNotSaved
        case ledgerUnreadable
        case tableNotMade
        case busy
    }

    /// What came of the system's dialog.
    enum Placement {
        case saved
        case cancelled
        case failed
    }

    /// What came of a full copy. Whoever asked for it says so.
    enum CopyEnd: Equatable {
        /// With what the file holds.
        case saved(Ledger)
        case cancelled
        case failed(Answer)
    }

    private(set) var phase = Phase.idle
    private(set) var answer: Answer?
    /// How many answers there were. It tells one from an equal one before it.
    private(set) var answersGiven = 0
    private(set) var lastSavedAt: Date?
    private(set) var today: Day

    private var placement: CheckedContinuation<Placement, Never>?
    private let snapshots: any SnapshotRepository
    private let files: any SnapshotFiles
    private let store: LastExportStore
    private let appVersion: String
    private let clock: any WallClock
    private let timeZone: TimeZone

    public init(
        snapshots: any SnapshotRepository,
        files: any SnapshotFiles,
        store: LastExportStore,
        appVersion: String,
        clock: any WallClock,
        timeZone: TimeZone
    ) {
        self.snapshots = snapshots
        self.files = files
        self.store = store
        self.appVersion = appVersion
        self.clock = clock
        self.timeZone = timeZone
        lastSavedAt = store.load()
        today = Day(clock.now, in: timeZone)
    }

    /// False from the tap until the file has its place, or is not going to have one.
    var acceptsTaps: Bool {
        phase == .idle
    }

    var isMaking: Bool {
        if case .making = phase { true } else { false }
    }

    var fileToPlace: ExportedFile? {
        if case .placing(let file) = phase { file } else { nil }
    }

    var tableToShare: URL? {
        if case .sharing(let table) = phase { table } else { nil }
    }

    /// Nil when no full copy was ever saved.
    var daysSinceLastCopy: Int? {
        lastSavedAt.map { today.daysSince(Day($0, in: timeZone)) }
    }

    /// "Copia completa". True when it was saved, which has to be said.
    func saveCopy() async -> Bool {
        report(await makeCopy())
    }

    /// Makes the copy and waits for its place. It says nothing by itself: the question has its own words.
    func makeCopy() async -> CopyEnd {
        guard acceptsTaps else { return .failed(.busy) }
        startMaking()
        let ledger: Ledger
        let now = clock.now
        do {
            ledger = try await snapshots.ledger()
        } catch {
            return .failed(finishMaking() ? .ledgerUnreadable : .copyNotSaved)
        }
        let snapshot = Snapshot(ledger: ledger, exportedAt: now, appVersion: appVersion)
        let file = await files.copy(of: snapshot, on: Day(now, in: timeZone))
        guard finishMaking() else { return .failed(.copyNotSaved) }
        switch await askForPlace(of: file) {
        case .saved:
            rememberCopy()
            return .saved(ledger)
        case .cancelled: return .cancelled
        case .failed: return .failed(.copyNotSaved)
        }
    }

    /// Says on the page how a copy ended. True when it was saved.
    @discardableResult
    func report(_ end: CopyEnd) -> Bool {
        switch end {
        case .saved: return true
        case .cancelled: return false
        case .failed(let answer):
            say(answer)
            return false
        }
    }

    /// The system's dialog closed.
    func placed(_ placement: Placement) {
        guard case .placing = phase else { return }
        phase = .idle
        self.placement?.resume(returning: placement)
        self.placement = nil
    }

    /// "Tabla para Excel".
    func shareTable() async {
        guard allowOpening() else { return }
        startMaking()
        do {
            let table = try await files.table(of: snapshots.listedMovements(), on: Day(clock.now, in: timeZone))
            guard finishMaking() else {
                say(.tableNotMade)
                return
            }
            phase = .sharing(table)
        } catch {
            finishMaking()
            say(.tableNotMade)
        }
    }

    /// The system's share sheet closed.
    func shared() {
        if case .sharing = phase { phase = .idle }
    }

    /// True when something can open. While a file is being made or placed it says why not.
    func allowOpening() -> Bool {
        guard acceptsTaps else {
            say(.busy)
            return false
        }
        answer = nil
        return true
    }

    func forgetAnswer() {
        answer = nil
    }

    /// The page that offers the copies went away: what it said goes with it, and nothing opens over another page.
    func pageLeft() {
        answer = nil
        switch phase {
        case .idle: break
        case .making: phase = .making(isAbandoned: true)
        case .placing: placed(.failed)
        case .sharing: phase = .idle
        }
    }

    /// The day can change while nobody looks.
    func refreshDay() {
        today = Day(clock.now, in: timeZone)
    }

    private func startMaking() {
        answer = nil
        phase = .making(isAbandoned: false)
    }

    /// False when the page was left, so there is nowhere to open the system's dialog.
    @discardableResult
    private func finishMaking() -> Bool {
        let isAbandoned = phase == .making(isAbandoned: true)
        phase = .idle
        // "Espera a que termine" is over.
        answer = nil
        return !isAbandoned
    }

    private func askForPlace(of file: ExportedFile) async -> Placement {
        await withCheckedContinuation { continuation in
            placement = continuation
            phase = .placing(file)
        }
    }

    private func rememberCopy() {
        let now = clock.now
        lastSavedAt = now
        store.keep(now)
        refreshDay()
    }

    private func say(_ answer: Answer) {
        self.answer = answer
        answersGiven += 1
    }
}
