import CoreDomain
import Foundation
import Observation

/// Reads the file the person picked and replaces the whole ledger with it, asking first when something can be lost.
/// One lives as long as the app: a Restore that has begun goes on when the page is left, and another file waits for it.
/// `docs/product/copies.md`, "Bringing a copy" and "The question".
@Observable
public final class RestoreModel {
    enum Phase: Equatable {
        case idle
        /// Read and compared. Leaving the page stops it.
        case reading
        /// Lands without asking. It finishes even if the page is left.
        case landing
        case refused(SnapshotRefusal)
        case asking(RestoreQuestion)
        case restored
    }

    /// What the page says under its row.
    enum Answer: Equatable {
        case notBrought
        /// Of a copy that was being saved from the question when it was closed.
        case export(ExportModel.Answer)
    }

    let exports: ExportModel
    private(set) var phase = Phase.idle

    private var isPageLeft = false
    private var hasFailed = false
    private var failures = 0
    /// It changes when a file is picked, refused or given up, so that a late answer finds that it is not awaited.
    private var attempt = 0
    private let snapshots: any SnapshotRepository
    private let files: any SnapshotFiles
    private let clock: any WallClock
    private let timeZone: TimeZone

    public init(
        exports: ExportModel,
        snapshots: any SnapshotRepository,
        files: any SnapshotFiles,
        clock: any WallClock,
        timeZone: TimeZone
    ) {
        self.exports = exports
        self.snapshots = snapshots
        self.files = files
        self.clock = clock
        self.timeZone = timeZone
    }

    var isBringing: Bool {
        phase == .reading || phase == .landing
    }

    var question: RestoreQuestion? {
        if case .asking(let question) = phase { question } else { nil }
    }

    var answer: Answer? {
        hasFailed ? .notBrought : exports.answer(on: .restore).map(Answer.export)
    }

    /// It tells an answer from an equal one before it.
    var answersGiven: Int {
        failures + exports.answersGiven
    }

    /// The copy and this phone. Empty when there is no question.
    var sides: [QuestionSide] {
        guard let question else { return [] }
        let madeAt = OccurredAt(question.copy.snapshot.exportedAt, in: timeZone)
        return QuestionSide.both(of: question, madeAt: MomentText(madeAt, today: Day(clock.now, in: timeZone)).text)
    }

    func pageOpened() {
        isPageLeft = false
        if phase == .restored { phase = .idle }
    }

    /// "Desde un archivo". True when the system's dialog can open.
    func chooseFile() -> Bool {
        guard phase == .idle else { return false }
        hasFailed = false
        return exports.allowOpening(on: .restore)
    }

    /// A file was picked. What landed, when it did without asking.
    func bring(from url: URL) async -> RestoredCopy? {
        guard phase == .idle, exports.acceptsTaps else { return nil }
        hasFailed = false
        phase = .reading
        attempt += 1
        let ownAttempt = attempt
        do {
            let copy = try await files.read(from: url)
            let phone = try await snapshots.ledger()
            guard attempt == ownAttempt else { return nil }
            guard copy.landsWithoutAsking(over: phone) else {
                phase = .asking(RestoreQuestion(bringing: copy, over: phone))
                return nil
            }
            return await landWithoutAsking(copy, over: phone)
        } catch {
            guard attempt == ownAttempt else { return nil }
            settle(error)
            return nil
        }
    }

    /// The system's dialog closed with an error in place of a file.
    func fileNotGiven() {
        guard phase == .idle else { return }
        phase = .refused(.cannotBeOpened)
    }

    /// "Reemplazar todo". What landed, when it did.
    func replace() async -> RestoredCopy? {
        guard var question, question.step == .waiting, exports.acceptsTaps else { return nil }
        question.start(.replacing)
        phase = .asking(question)
        do {
            let landed = try await snapshots.restore(question.copy.snapshot.ledger, replacing: question.phone)
            return finish(question.copy, landed: landed)
        } catch .changedSinceShown {
            question.refuseChanged(current: try? await snapshots.ledger())
        } catch {
            question.failReplacing()
        }
        phase = .asking(question)
        return nil
    }

    /// "Guardar antes en un archivo". True when the page has to say that the copy was saved: the question was closed
    /// meanwhile.
    func saveFirst() async -> Bool {
        guard var question, question.step == .waiting else { return false }
        question.start(.savingFirst)
        phase = .asking(question)
        let ownAttempt = attempt
        let end = await exports.makeCopy(for: .restore)
        guard attempt == ownAttempt else { return exports.report(end) }
        let current = try? await snapshots.ledger()
        guard attempt == ownAttempt else { return exports.report(end) }
        question.finishSaving(end, current: current)
        phase = .asking(question)
        return false
    }

    /// "Cancelar", or the sheet was closed. A copy being saved goes on, and the page says how it ends.
    func close() {
        switch phase {
        case .idle, .reading, .landing, .restored: return
        case .asking(let question) where question.step == .replacing: return
        case .refused, .asking:
            attempt += 1
            phase = .idle
        }
    }

    /// A file that was still being read is given up, and what the page said goes with it.
    func pageLeft() {
        isPageLeft = true
        hasFailed = false
        exports.pageLeft(.restore)
        guard phase == .reading else { return }
        attempt += 1
        phase = .idle
    }

    private func landWithoutAsking(_ copy: SnapshotReading, over phone: Ledger) async -> RestoredCopy? {
        phase = .landing
        do {
            return finish(copy, landed: try await snapshots.restore(copy.snapshot.ledger, replacing: phone))
        } catch .changedSinceShown {
            guard let current = try? await snapshots.ledger() else {
                fail()
                return nil
            }
            // Nobody is there to answer it, and nothing was written.
            phase = isPageLeft ? .idle : .asking(RestoreQuestion(bringing: copy, over: current))
        } catch {
            fail()
        }
        return nil
    }

    private func finish(_ copy: SnapshotReading, landed: LedgerCounts) -> RestoredCopy {
        phase = .restored
        return RestoredCopy(
            madeOn: Day(copy.snapshot.exportedAt, in: timeZone), landed: landed, today: Day(clock.now, in: timeZone))
    }

    private func settle(_ error: DomainError) {
        if case .snapshotRefused(let refusal) = error {
            phase = .refused(refusal)
        } else {
            fail()
        }
    }

    private func fail() {
        phase = .idle
        guard !isPageLeft else { return }
        hasFailed = true
        failures += 1
    }
}
