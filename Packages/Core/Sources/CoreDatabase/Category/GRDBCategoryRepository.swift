import CoreDomain
import Foundation
import GRDB

public final class GRDBCategoryRepository: CategoryRepository {
    private let database: AppDatabase
    private let clock: any WallClock

    public init(database: AppDatabase, clock: any WallClock) {
        self.database = database
        self.clock = clock
    }

    public var categories: any AsyncSequence<[CoreDomain.Category], DomainError> {
        let observation = ValueObservation.tracking { db in
            try CategoryRecord.live()
                .order(CategoryRecord.createdAt)
                .fetchAll(db)
                .map { try CoreDomain.Category($0) }
        }
        return DomainFailingSequence(observation.values(in: database.writer))
    }

    public var list: any AsyncSequence<CategoryList, DomainError> {
        let observation = ValueObservation.tracking { db in
            try CategoryList(reading: db)
        }
        return DomainFailingSequence(observation.values(in: database.writer))
    }

    public func add(_ draft: CategoryDraft) async throws(DomainError) -> CoreDomain.Category {
        try await write { db, now in
            let categories = try CategoryRecord.live().fetchAll(db).map { try CoreDomain.Category($0) }
            let category = CoreDomain.Category(
                id: CategoryID(UUID().uuidString),
                name: try categories.name(draft.name, for: nil, type: draft.type),
                iconID: draft.iconID, colorID: draft.colorID, type: draft.type, createdAt: now)
            let record = CategoryRecord(category, writtenAt: now.epochMilliseconds)
            try record.insert(db)
            // The row keeps whole milliseconds, so the answer is read from it.
            return try CoreDomain.Category(record)
        }
    }

    public func edit(_ id: CategoryID, with changes: CategoryChanges) async throws(DomainError) {
        try await write { db, now in
            let categories = try CategoryRecord.live().fetchAll(db).map { try CoreDomain.Category($0) }
            guard let stored = categories.first(where: { $0.id == id }) else { throw DomainError.categoryGone }
            var assignments = [CategoryRecord.updatedAt.set(to: now.epochMilliseconds)]
            if let typed = changes.name {
                let name = try categories.name(typed, for: id, type: stored.type)
                assignments.append(CategoryRecord.name.set(to: name))
            }
            if let iconID = changes.iconID {
                assignments.append(CategoryRecord.iconID.set(to: iconID))
            }
            if let colorID = changes.colorID {
                assignments.append(CategoryRecord.colorID.set(to: colorID))
            }
            try CategoryRecord.live(id).updateAll(db, assignments)
        }
    }

    public func delete(_ id: CategoryID) async throws(DomainError) {
        try await write { db, now in
            let deleted = try CategoryRecord.live(id).updateAll(
                db,
                Column("deletedAt").set(to: now.epochMilliseconds),
                CategoryRecord.updatedAt.set(to: now.epochMilliseconds))
            guard deleted == 1 else { throw DomainError.categoryGone }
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
