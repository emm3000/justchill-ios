import CoreDomain
import Foundation
import GRDB

public final class GRDBAccountRepository: AccountRepository {
    private let database: AppDatabase
    private let clock: any WallClock

    public init(database: AppDatabase, clock: any WallClock) {
        self.database = database
        self.clock = clock
    }

    public var accounts: any AsyncSequence<[Account], DomainError> {
        let observation = ValueObservation.tracking { db in
            try AccountRecord.liveOldestFirst().fetchAll(db).map { try Account($0) }
        }
        return DomainFailingSequence(observation.values(in: database.writer))
    }

    public var countedAccounts: any AsyncSequence<[CountedAccount], DomainError> {
        let observation = ValueObservation.tracking { db in
            try AccountRecord.liveOldestFirst().fetchAll(db).map { record in
                let account = try Account(record)
                let movements = try AccountRecord.liveMovements(of: account.id).fetchCount(db)
                return CountedAccount(account: account, movements: movements)
            }
        }
        return DomainFailingSequence(observation.values(in: database.writer))
    }

    public func add(name: String, type: AccountType) async throws(DomainError) -> Account {
        try await write { db, now in
            let accounts = try AccountRecord.liveOldestFirst().fetchAll(db).map { try Account($0) }
            let account = Account(
                id: AccountID(UUID().uuidString), name: try accounts.name(name, for: nil), type: type)
            try AccountRecord(account, writtenAt: now.epochMilliseconds).insert(db)
            return account
        }
    }

    public func edit(_ id: AccountID, name: String, type: AccountType) async throws(DomainError) {
        try await write { db, now in
            let accounts = try AccountRecord.liveOldestFirst().fetchAll(db).map { try Account($0) }
            guard accounts.contains(where: { $0.id == id }) else { throw DomainError.accountGone }
            let stored = try accounts.name(name, for: id)
            try AccountRecord.live(id).updateAll(
                db,
                AccountRecord.name.set(to: stored),
                AccountRecord.type.set(to: type.rawValue),
                AccountRecord.updatedAt.set(to: now.epochMilliseconds))
        }
    }

    public func delete(_ id: AccountID) async throws(DomainError) {
        try await write { db, now in
            let accounts = try AccountRecord.liveOldestFirst().fetchAll(db).map { try Account($0) }
            guard accounts.contains(where: { $0.id == id }) else { return }
            let movements = try AccountRecord.liveMovements(of: id).fetchCount(db)
            if let refusal = accounts.deletionRefusal(movements: movements) { throw refusal }
            try AccountRecord.live(id).updateAll(
                db,
                Column("deletedAt").set(to: now.epochMilliseconds),
                AccountRecord.updatedAt.set(to: now.epochMilliseconds))
        }
    }

    /// One transaction: when `change` throws, nothing it wrote stays.
    private func write<Value: Sendable>(
        _ change: @escaping @Sendable (Database, Date) throws -> Value
    ) async throws(DomainError) -> Value {
        let now = clock.now
        do {
            return try await database.writer.write { db in try change(db, now) }
        } catch {
            throw DomainError(translating: error)
        }
    }
}
