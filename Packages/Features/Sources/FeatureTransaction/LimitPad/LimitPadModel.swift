import CoreDomain
import CoreUI
import Foundation
import Observation

@Observable
public final class LimitPadModel {
    enum Phase: Equatable {
        case loading
        case loaded(LimitPadContents)
        case failed
    }

    struct ReadRequest: Equatable {
        let month: Month
        let attempt: Int
    }

    enum Note: Equatable {
        case quiet
        case missingAmount
        case notSaved
        case notRemoved
    }

    private enum LastTry {
        case none
        case writing
        case answered(Note)
        case done
    }

    private(set) var typedAmount = TypedAmount()
    private(set) var failedReads = 0
    private(set) var failedTries = 0
    private var reading = Reading<MonthLedger>.waiting
    private var ledgerWhenWriting: MonthLedger?
    private var lastTry = LastTry.none
    private var attempt = 1
    private var month: Month

    private let movements: any MovementRepository
    private let limits: any MonthlyLimitRepository
    private let clock: any WallClock
    private let timeZone: TimeZone

    public init(
        movements: any MovementRepository,
        limits: any MonthlyLimitRepository,
        clock: any WallClock,
        timeZone: TimeZone
    ) {
        self.movements = movements
        self.limits = limits
        self.clock = clock
        self.timeZone = timeZone
        month = Day(clock.now, in: timeZone).month
    }

    var phase: Phase {
        if reading.hasFailed { return .failed }
        guard let ledger = ledgerWhenWriting ?? reading.value else { return .loading }
        return .loaded(LimitPadContents(ledger))
    }

    var note: Note {
        switch lastTry {
        case .none, .writing, .done: .quiet
        case .answered(let note): note
        }
    }

    var acceptsTaps: Bool {
        switch lastTry {
        case .none, .answered: true
        case .writing, .done: false
        }
    }

    var readRequest: ReadRequest {
        ReadRequest(month: month, attempt: attempt)
    }

    func observe() async {
        let requestedMonth = month
        do {
            for try await ledger in movements.ledger(for: requestedMonth) {
                // The Month can change before the screen stops this read.
                guard requestedMonth == month else { return }
                // Also when the first read failed and the Month changed before "Reintentar".
                if reading.value == nil { open(with: ledger.limit) }
                reading = .read(ledger)
            }
        } catch {
            guard !Task.isCancelled, requestedMonth == month, reading.isWaiting else { return }
            reading = .failed
            failedReads += 1
        }
    }

    func readAgain() {
        reading = .waiting
        attempt += 1
    }

    func dayChanged() {
        month = Day(clock.now, in: timeZone).month
    }

    func press(_ key: AmountKeypadKey) {
        edit { $0.press(key) }
    }

    func clear() {
        edit { $0.clear() }
    }

    func save() async -> Bool {
        guard acceptsTaps else { return false }
        guard let limit = MonthlyLimit(typedAmount.amount) else {
            answer(.missingAmount)
            return false
        }
        return await write(orSay: .notSaved) { () async throws(DomainError) in try await limits.set(limit) }
    }

    func remove() async -> Bool {
        guard acceptsTaps else { return false }
        return await write(orSay: .notRemoved) { () async throws(DomainError) in try await limits.removeLimit() }
    }

    private func write(orSay failure: Note, _ change: () async throws(DomainError) -> Void) async -> Bool {
        lastTry = .writing
        ledgerWhenWriting = reading.value
        do {
            try await change()
            lastTry = .done
            return true
        } catch {
            ledgerWhenWriting = nil
            answer(failure)
            return false
        }
    }

    private func answer(_ note: Note) {
        lastTry = .answered(note)
        failedTries += 1
    }

    private func open(with limit: Amount?) {
        guard let limit = limit.flatMap({ MonthlyLimit(cuttingCentsOf: $0) }) else { return }
        typedAmount = TypedAmount(limit.amount)
    }

    private func edit(_ change: (inout TypedAmount) -> Void) {
        guard acceptsTaps else { return }
        change(&typedAmount)
        // Zero would be refused again, so what was said stays.
        if typedAmount.amount > .zero { lastTry = .none }
    }
}
