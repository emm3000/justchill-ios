import CoreDomain
import Foundation
import Observation

@Observable
public final class SplitModel {
    enum Phase: Equatable {
        case loading
        case loaded(SplitContents)
        case gone
        case failed
    }

    struct Answer: Equatable {
        let line: SplitLine?
        let hasSaveFailed: Bool
        let given: Int
    }

    private struct Reads {
        var spend = Reading<Movement?>.waiting
        var ledger = Reading<LoanLedger>.waiting
        var accounts = Reading<[Account]>.waiting
        var categories = Reading<[CoreDomain.Category]>.waiting
    }

    private enum LastTry {
        case none
        case saving
        case failed
        case dateRefused
        case done
    }

    private(set) var typedName = ""
    private(set) var nameRefusal: SplitNameRefusal?
    private(set) var refusedNames = 0
    private(set) var failedReads = 0
    private(set) var readAttempt = 1

    private var people: [SplitPerson] = []
    private var hasUnreviewedChange = false
    private var answersGiven = 0
    private var lastTry = LastTry.none
    private var reads = Reads()
    // Its own writes are read too before the page is gone, and they must not move what is on screen.
    private var readsWhenSaveBegan: Reads?
    private var hasLaterReadFailed = false

    private let movementID: MovementID
    private let movements: any MovementRepository
    private let loans: any LoanRepository
    private let accounts: any AccountRepository
    private let categories: any CategoryRepository
    private let clock: any WallClock
    private let timeZone: TimeZone

    public init(
        movementID: MovementID,
        movements: any MovementRepository,
        loans: any LoanRepository,
        accounts: any AccountRepository,
        categories: any CategoryRepository,
        clock: any WallClock,
        timeZone: TimeZone
    ) {
        self.movementID = movementID
        self.movements = movements
        self.loans = loans
        self.accounts = accounts
        self.categories = categories
        self.clock = clock
        self.timeZone = timeZone
    }

    var phase: Phase {
        if shown.spend.hasFailed || shown.ledger.hasFailed || shown.accounts.hasFailed || shown.categories.hasFailed {
            return .failed
        }
        guard let stored = shown.spend.value, let ledger = shown.ledger.value, shown.accounts.value != nil,
            let categories = shown.categories.value
        else { return .loading }
        guard let spend = stored else { return .gone }
        return .loaded(
            SplitContents(
                spend: spend,
                name: spend.splitName(liveCategoryName: categories.first { $0.id == spend.categoryID }?.name),
                people: people,
                shares: SplitShares(of: spend.amount, among: people),
                knownPeople: ledger.offered(for: .lent).matching(typedName).map { person in
                    SplitContents.KnownPerson(person: person, isIn: isIn(person))
                }
            ))
    }

    var contents: SplitContents? {
        if case .loaded(let contents) = phase { contents } else { nil }
    }

    var line: SplitLine? {
        guard let contents else { return nil }
        if hasUnreviewedChange { return .spendChanged }
        let split: Split?
        do {
            split = try Split(of: contents.spend, among: people)
        } catch {
            if case .splitRefused(let refusal) = error, let line = SplitLine(saying: refusal) { return line }
            split = nil
        }
        if lastTry == .dateRefused { return .dateAfterToday }
        guard !isNameTyped else { return nameRefusal == nil ? .nameNotAdded(typedName.withoutOuterSpaces) : nil }
        return split.map { .ready($0, liveAccountName: liveAccountName(of: contents.spend)) }
    }

    var answer: Answer {
        Answer(line: line, hasSaveFailed: lastTry == .failed, given: answersGiven)
    }

    var split: Split? {
        if case .ready(let split, _) = line { split } else { nil }
    }

    var acceptsTaps: Bool {
        switch lastTry {
        case .none, .failed, .dateRefused: true
        case .saving, .done: false
        }
    }

    var isNameTyped: Bool {
        !typedName.withoutOuterSpaces.isEmpty
    }

    var hasChanges: Bool {
        contents != nil && (!people.isEmpty || isNameTyped)
    }

    func observe() async {
        async let spendEnd: Void = followSpend()
        async let ledgerEnd: Void = followLedger()
        async let accountsEnd: Void = followAccounts()
        async let categoriesEnd: Void = followCategories()
        _ = await (spendEnd, ledgerEnd, accountsEnd, categoriesEnd)
    }

    func readAgain() {
        if reads.spend.hasFailed { reads.spend = .waiting }
        if reads.ledger.hasFailed { reads.ledger = .waiting }
        if reads.accounts.hasFailed { reads.accounts = .waiting }
        if reads.categories.hasFailed { reads.categories = .waiting }
        readAttempt += 1
    }

    func changeName(to name: String) {
        guard acceptsTaps, contents != nil, name != typedName else { return }
        readAgainIfLaterReadFailed()
        typedName = name
        nameRefusal = nil
        if lastTry == .failed { lastTry = .none }
    }

    func addTyped() {
        guard acceptsTaps, contents != nil, isNameTyped else { return }
        readAgainIfLaterReadFailed()
        do {
            let typed = try Person(typed: typedName)
            let person = reads.ledger.value?.person(typed.key) ?? typed
            guard !isIn(person) else { return refuseName(.alreadyIn) }
            add(person)
        } catch {
            if error == .personIsUser { refuseName(.personIsUser) }
        }
    }

    func toggle(_ person: Person) {
        guard isIn(person) else {
            guard acceptsTaps, contents != nil else { return }
            add(person)
            return
        }
        remove(person.key)
    }

    func remove(_ key: PersonKey) {
        touch {
            people.removeAll { $0.person.key == key }
            nameRefusal = nil
        }
    }

    func reviewShares() {
        touch {}
    }

    func changeShare(of key: PersonKey, to amount: Amount) {
        guard amount > .zero, let index = people.firstIndex(where: { $0.person.key == key }),
            people[index].changedShare != amount
        else { return }
        touch { people[index] = SplitPerson(person: people[index].person, changedShare: amount) }
    }

    func makeSharesEqual() {
        touch { people = people.map { SplitPerson(person: $0.person) } }
    }

    func save() async -> Split? {
        guard acceptsTaps, let split else { return nil }
        readAgainIfLaterReadFailed()
        lastTry = .saving
        readsWhenSaveBegan = reads
        do {
            let written = try await movements.split(
                split.originalSpend, into: people, today: Day(clock.now, in: timeZone))
            lastTry = .done
            return written
        } catch {
            readsWhenSaveBegan = nil
            settle(error)
            noticeChange(from: split.originalSpend)
            return nil
        }
    }

    private var shown: Reads {
        readsWhenSaveBegan ?? reads
    }

    private func isIn(_ person: Person) -> Bool {
        people.contains { $0.person.key == person.key }
    }

    private func liveAccountName(of spend: Movement) -> String? {
        shown.accounts.value?.first { $0.id == spend.accountID }?.name
    }

    private func add(_ person: Person) {
        touch { people.append(SplitPerson(person: person)) }
        typedName = ""
        nameRefusal = nil
    }

    private func refuseName(_ refusal: SplitNameRefusal) {
        nameRefusal = refusal
        refusedNames += 1
    }

    private func touch(_ change: () -> Void) {
        guard acceptsTaps, contents != nil else { return }
        readAgainIfLaterReadFailed()
        change()
        hasUnreviewedChange = false
        lastTry = .none
    }

    private func readAgainIfLaterReadFailed() {
        guard hasLaterReadFailed else { return }
        hasLaterReadFailed = false
        readAttempt += 1
    }

    private func settle(_ error: DomainError) {
        guard !Task.isCancelled else {
            lastTry = .none
            return
        }
        switch error {
        case .movementNotFound:
            lastTry = .none
            reads.spend = .read(nil)
        case .changedSinceShown:
            lastTry = .none
            sayThatSpendChanged()
        case .occurredAfterToday:
            lastTry = .dateRefused
            answersGiven += 1
        default:
            lastTry = .failed
            answersGiven += 1
        }
    }

    private func receive(_ spend: Movement?) {
        let before = reads.spend.value.flatMap(\.self)
        reads.spend = .read(spend)
        guard acceptsTaps, let before else { return }
        noticeChange(from: before)
    }

    private func noticeChange(from before: Movement) {
        guard let spend = reads.spend.value.flatMap(\.self), spend != before else { return }
        if lastTry == .failed { lastTry = .none }
        if !people.isEmpty, !hasUnreviewedChange { sayThatSpendChanged() }
    }

    private func sayThatSpendChanged() {
        hasUnreviewedChange = true
        answersGiven += 1
    }

    private func followSpend() async {
        await follow(movements.movement(movementID), into: \.spend) { receive($0) }
    }

    private func followLedger() async {
        await follow(loans.ledger, into: \.ledger) { reads.ledger = .read($0) }
    }

    private func followAccounts() async {
        await follow(accounts.accounts, into: \.accounts) { reads.accounts = .read($0) }
    }

    private func followCategories() async {
        await follow(categories.categories, into: \.categories) { reads.categories = .read($0) }
    }

    private func follow<Value: Sendable>(
        _ values: any AsyncSequence<Value, DomainError>,
        into reading: WritableKeyPath<Reads, Reading<Value>>,
        receive: (Value) -> Void
    ) async {
        do {
            for try await value in values {
                receive(value)
            }
        } catch {
            guard !Task.isCancelled else { return }
            guard reads[keyPath: reading].isWaiting else {
                hasLaterReadFailed = true
                return
            }
            // Before it is marked: several can fail together, and the person is told once.
            if phase != .failed { failedReads += 1 }
            reads[keyPath: reading] = .failed
        }
    }
}
