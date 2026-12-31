import CoreDomain
import Foundation
import Observation

@Observable
public final class ExportModel {
    enum Phase: Equatable {
        case idle
        case making(isAbandoned: Bool)
        case placing(ExportedFile)
        case sharing(URL)
    }

    enum Answer: Equatable {
        case copyNotSaved
        case ledgerUnreadable
        case tableNotMade
        case busy
    }

    enum Placement {
        case saved
        case cancelled
        case failed
    }

    enum CopyEnd: Equatable {
        case saved(Ledger)
        case cancelled
        case failed(Answer)
    }

    private(set) var phase = Phase.idle
    private(set) var answer: Answer?
    private(set) var answersGiven = 0
    private(set) var lastSavedAt: Date?
    private(set) var today: Day

    private var asker = CopiesPage.settings
    private var answerPage = CopiesPage.settings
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

    var acceptsTaps: Bool {
        phase == .idle
    }

    var isMaking: Bool {
        if case .making = phase { true } else { false }
    }

    var fileToPlace: ExportedFile? {
        if case .placing(let file) = phase { file } else { nil }
    }

    // Only one page opens the system's dialog: a second one would answer for a file that is not its own.
    func asksForPlace(on page: CopiesPage) -> Bool {
        page == asker && fileToPlace != nil
    }

    func answer(on page: CopiesPage) -> Answer? {
        page == answerPage ? answer : nil
    }

    var tableToShare: URL? {
        if case .sharing(let table) = phase { table } else { nil }
    }

    var daysSinceLastCopy: Int? {
        lastSavedAt.map { today.daysSince(Day($0, in: timeZone)) }
    }

    func saveCopy() async -> Bool {
        report(await makeCopy(for: .settings))
    }

    func makeCopy(for page: CopiesPage) async -> CopyEnd {
        guard acceptsTaps else { return .failed(.busy) }
        startMaking(for: page)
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

    @discardableResult
    func report(_ end: CopyEnd) -> Bool {
        switch end {
        case .saved: return true
        case .cancelled: return false
        case .failed(let answer):
            say(answer, on: asker)
            return false
        }
    }

    func placed(_ placement: Placement) {
        guard case .placing = phase else { return }
        phase = .idle
        self.placement?.resume(returning: placement)
        self.placement = nil
    }

    func shareTable() async {
        guard allowOpening(on: .settings) else { return }
        startMaking(for: .settings)
        do {
            let table = try await files.table(of: snapshots.listedMovements(), on: Day(clock.now, in: timeZone))
            guard finishMaking() else {
                say(.tableNotMade, on: .settings)
                return
            }
            phase = .sharing(table)
        } catch {
            finishMaking()
            say(.tableNotMade, on: .settings)
        }
    }

    func shared() {
        if case .sharing = phase { phase = .idle }
    }

    func allowOpening(on page: CopiesPage) -> Bool {
        guard acceptsTaps else {
            say(.busy, on: page)
            return false
        }
        answer = nil
        return true
    }

    func forgetAnswer() {
        answer = nil
    }

    func pageLeft(_ page: CopiesPage) {
        if page == answerPage { answer = nil }
        guard page == asker else { return }
        asker = .settings
        switch phase {
        case .idle: break
        case .making: phase = .making(isAbandoned: true)
        case .placing: placed(.failed)
        case .sharing: phase = .idle
        }
    }

    func refreshDay() {
        today = Day(clock.now, in: timeZone)
    }

    private func startMaking(for page: CopiesPage) {
        asker = page
        answer = nil
        phase = .making(isAbandoned: false)
    }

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

    private func say(_ answer: Answer, on page: CopiesPage) {
        answerPage = page
        self.answer = answer
        answersGiven += 1
    }
}
